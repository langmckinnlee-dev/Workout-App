/// What an exercise was done with. Saved by name, so don't rename the values
/// (changing a label is fine).
enum Equipment {
  barbell('Barbell'),
  dumbbell('Dumbbell'),
  kettlebell('Kettlebell'),
  ezBar('EZ bar'),
  trapBar('Trap bar'),
  smithMachine('Smith machine'),
  machine('Machine'),
  cableRope('Cable: rope'),
  cableStraightBar('Cable: straight bar'),
  cableVBar('Cable: V-bar'),
  cableWideBar('Cable: wide bar'),
  cableHandle('Cable: single handle'),
  band('Resistance band'),
  chainBelt('Chain belt'),

  /// Something the user named themselves, see [Exercise.customEquipment].
  other('Other');

  const Equipment(this.label);

  final String label;
}
