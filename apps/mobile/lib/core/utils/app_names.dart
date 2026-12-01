import '../config/constants.dart';

/// Names of the known payment apps, for when Android does not give a label
/// (tests, or an app that is not installed any more).
const knownAppNames = <String, String>{
  PaymentPackages.maybank: 'Maybank',
  PaymentPackages.tng: "Touch 'n Go",
  PaymentPackages.grab: 'Grab',
  PaymentPackages.googleWallet: 'Google Wallet',
  PaymentPackages.fakeGeneric: 'Fake Bank',
};

/// The best name for [packageName] given the [labels] Android returned.
String appNameOf(String packageName, [Map<String, String> labels = const {}]) {
  final label = labels[packageName];
  if (label != null && label != packageName) return label;
  return knownAppNames[packageName] ?? label ?? packageName;
}
