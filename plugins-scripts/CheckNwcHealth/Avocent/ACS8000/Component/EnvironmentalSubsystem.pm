package CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem;
our @ISA = qw(Monitoring::GLPlugin::SNMP::Item);
use strict;

# Hardware health of an Avocent (Vertiv) ACS 8000 KVM console server,
# read from ACS8000-MIB: the state of power supply 1 and 2, the current
# CPU and board temperature, and the PSU input voltages. The device
# stores the voltages in hundredths of a volt; the MIB documents a
# normal range of 11.06-12.98 V, which is the default threshold.
# Objects the device does not answer (older firmware) are skipped,
# never treated as an error. A power supply which is off is a WARNING
# (lost redundancy).

sub init {
  my ($self) = @_;
  $self->get_snmp_objects('ACS8000-MIB', (qw(
      acsHostName acsProductModel acsSerialNumber acsFirmwareVersion
      acsPowerSupplyNumber
      acsPowerSupplyStatePw1 acsPowerSupplyStatePw2
      acsSensorsInternalCurrentCPUTemperature
      acsSensorsInternalCurrentBoardTemperature
      acsSensorsVoltagePowerSupply1 acsSensorsVoltagePowerSupply2)));
  $self->{power_supplies} = [];
  $self->{temperatures} = [];
  $self->{voltages} = [];
  foreach my $index (1, 2) {
    # A single-PSU model does not report the other supply; only build a
    # PSU item when the device says there is that many (and answers it).
    my $count = $self->{acsPowerSupplyNumber} // 2;
    last if $index > $count;
    next if ! defined $self->{'acsPowerSupplyStatePw'.$index};
    push(@{$self->{power_supplies}},
        CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::PowerSupply->new(
            index => $index,
            state => $self->{'acsPowerSupplyStatePw'.$index},
    ));
  }
  foreach (['cpu', 'acsSensorsInternalCurrentCPUTemperature'],
      ['board', 'acsSensorsInternalCurrentBoardTemperature']) {
    my ($name, $oid) = @{$_};
    next if ! defined $self->{$oid};
    push(@{$self->{temperatures}},
        CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::Temperature->new(
            name => $name,
            temperature => $self->{$oid},
    ));
  }
  foreach my $index (1, 2) {
    my $oid = 'acsSensorsVoltagePowerSupply'.$index;
    next if ! defined $self->{$oid};
    push(@{$self->{voltages}},
        CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::Voltage->new(
            index => $index,
            voltage_raw => $self->{$oid},
    ));
  }
}

sub check {
  my ($self) = @_;
  # Mainboard identification: the product model plus serial and firmware,
  # reported as an OK message so it shows up in the default output (house
  # pattern as in the OneOS mainboard identification). Skipped silently
  # when the device does not answer the model object (older firmware).
  if (defined $self->{acsProductModel}) {
    my @segments;
    push(@segments, sprintf 'serial %s', $self->{acsSerialNumber})
        if defined $self->{acsSerialNumber};
    push(@segments, sprintf 'firmware %s', $self->{acsFirmwareVersion})
        if defined $self->{acsFirmwareVersion};
    $self->add_info($self->{acsProductModel} .
        (scalar(@segments) ? ' (' . join(', ', @segments) . ')' : ''));
    $self->add_ok();
  }
  # A fixed order, so that the output text does not change between runs.
  $self->SUPER::check([qw(power_supplies temperatures voltages)]);
}


package CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::PowerSupply;
our @ISA = qw(Monitoring::GLPlugin::SNMP::Item);
use strict;

sub init {
  my ($self, %params) = @_;
  $self->{$_} = $params{$_} foreach keys %params;
}

sub internal_name {
  my ($self) = @_;
  # --blacklist psu:2
  return 'psu_'.$self->{index};
}

sub check {
  my ($self) = @_;
  # A power supply which is not installed is a free slot, not a fault.
  return if $self->{state} eq 'powerNotInstaled';
  if ($self->{state} eq 'statePowerOn') {
    $self->add_info(sprintf 'power supply %d is on', $self->{index});
    $self->add_ok();
  } elsif ($self->{state} eq 'statePowerOff') {
    # The device still runs on the other power supply, so this is lost
    # redundancy. --mitigation ok, if only one PSU is connected on purpose.
    $self->add_warning_mitigation(sprintf 'power supply %d is off',
        $self->{index});
  } else {
    $self->add_unknown(sprintf 'power supply %d has unknown state %s',
        $self->{index}, $self->{state});
    return;
  }
}


package CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::Temperature;
our @ISA = qw(Monitoring::GLPlugin::SNMP::Item);
use strict;

sub init {
  my ($self, %params) = @_;
  $self->{$_} = $params{$_} foreach keys %params;
}

sub internal_name {
  my ($self) = @_;
  # --blacklist temp_cpu
  return 'temp_'.$self->{name};
}

sub check {
  my ($self) = @_;
  my $label = $self->{name}.'_temperature';
  $self->add_info(sprintf '%s temperature is %sC',
      $self->{name}, $self->{temperature});
  $self->set_thresholds(
      metric => $label,
      warning => $self->{name} eq 'cpu' ? 80 : 60,
      critical => $self->{name} eq 'cpu' ? 90 : 70,
  );
  $self->add_message($self->check_thresholds(
      metric => $label,
      value => $self->{temperature},
  ));
  $self->add_perfdata(
      label => $label,
      value => $self->{temperature},
  );
}


package CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem::Voltage;
our @ISA = qw(Monitoring::GLPlugin::SNMP::Item);
use strict;

sub init {
  my ($self, %params) = @_;
  $self->{$_} = $params{$_} foreach keys %params;
  # The device stores the voltage in hundredths of a volt.
  $self->{voltage} = $self->{voltage_raw} / 100;
}

sub internal_name {
  my ($self) = @_;
  # --blacklist voltage_1
  return 'voltage_'.$self->{index};
}

sub check {
  my ($self) = @_;
  my $label = 'psu'.$self->{index}.'_voltage';
  $self->add_info(sprintf 'power supply %d voltage is %.2fV',
      $self->{index}, $self->{voltage});
  # The MIB documents a normal range of 11.06-12.98 V. A plain (non-@)
  # range alerts when the value is outside the range.
  $self->set_thresholds(
      metric => $label,
      warning => '11.06:12.98',
      critical => '11.06:12.98',
  );
  $self->add_message($self->check_thresholds(
      metric => $label,
      value => $self->{voltage},
  ));
  $self->add_perfdata(
      label => $label,
      value => $self->{voltage},
  );
}
