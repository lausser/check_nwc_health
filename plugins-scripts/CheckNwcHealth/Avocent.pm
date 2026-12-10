package CheckNwcHealth::Avocent;
our @ISA = qw(CheckNwcHealth::Device);
use strict;


# Avocent (Vertiv) devices that answer the ACS8000-MIB (enterprise
# 1.3.6.1.4.1.10418.26) are detected by the capability probe in
# CheckNwcHealth::Device::classify(). The ACS 8000 series KVM console
# servers (acs8048/acs8032/..., product branch
# 1.3.6.1.4.1.10418.26.1.x) are reblessed into
# CheckNwcHealth::Avocent::ACS8000. Any other Avocent product that
# lands here has no model class yet and falls back to
# CheckNwcHealth::Generic via no_such_mode().

sub init {
  my ($self) = @_;
  # Fine-tune by the device's model fingerprint: the ACS 8000 series
  # identifies on the product branch 1.3.6.1.4.1.10418.26.1.x (already
  # fetched, no extra SNMP request).
  if ($self->{sysobjectid} =~ /^\.?1\.3\.6\.1\.4\.1\.10418\.26\.1\./) {
    $self->rebless('CheckNwcHealth::Avocent::ACS8000');
  }
  if (ref($self) ne "CheckNwcHealth::Avocent") {
    $self->init();
  } else {
    $self->no_such_mode();
  }
}
