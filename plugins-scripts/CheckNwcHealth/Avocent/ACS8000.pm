package CheckNwcHealth::Avocent::ACS8000;
our @ISA = qw(CheckNwcHealth::Avocent);
use strict;


# Avocent (Vertiv) ACS 8000 KVM console servers (ACS8048 and siblings).
# Mode dispatch:
# hardware-health = power supply states, CPU/board temperature and the
# PSU input voltages, all from ACS8000-MIB.
# cpu-load: ACS8000-MIB has no utilization values. The device answers
# the standard UCD CPU counters (ssCpuRaw*) and the UCD load-average
# table, so those are used; HOST-RESOURCES per-core load is only the
# fallback for a unit that answers neither.
# memory-usage: ACS8000-MIB has no memory values either. UCD physical
# memory comes first (it does not count buffers and cache as used
# memory); HOST-RESOURCES is only the fallback.
# Every other mode fails with no_such_mode().

sub init {
  my ($self) = @_;
  if ($self->mode =~ /device::hardware::health/) {
    $self->analyze_and_check_environmental_subsystem("CheckNwcHealth::Avocent::ACS8000::Component::EnvironmentalSubsystem");
    $self->reduce_messages_short('environmental hardware working fine');
  } elsif ($self->mode =~ /device::hardware::load/) {
    if ($self->implements_mib('UCD-SNMP-MIB')) {
      $self->analyze_and_check_cpu_subsystem("CheckNwcHealth::UCDMIB::Component::CpuSubsystem");
      $self->analyze_and_check_load_subsystem("CheckNwcHealth::UCDMIB::Component::LoadSubsystem");
    } elsif ($self->implements_mib('HOST-RESOURCES-MIB', 'hrProcessorTable')) {
      $self->analyze_and_check_cpu_subsystem("CheckNwcHealth::HOSTRESOURCESMIB::Component::CpuSubsystem");
    } else {
      $self->no_such_mode();
    }
  } elsif ($self->mode =~ /device::hardware::memory/) {
    if ($self->implements_mib('UCD-SNMP-MIB')) {
      $self->analyze_and_check_mem_subsystem("CheckNwcHealth::UCDMIB::Component::MemSubsystem");
    } elsif ($self->implements_mib('HOST-RESOURCES-MIB', 'hrStorageTable')) {
      $self->analyze_and_check_mem_subsystem("CheckNwcHealth::HOSTRESOURCESMIB::Component::MemSubsystem");
    } else {
      $self->no_such_mode();
    }
  } else {
    $self->no_such_mode();
  }
}
