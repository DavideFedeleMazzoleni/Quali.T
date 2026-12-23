import 'package:url_launcher/url_launcher.dart';

/// Apre un link esterno (telefono, mappe). Restituisce false se non è possibile.
Future<bool> openExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Uri directionsUri(double lat, double lng) => Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking');

Uri phoneUri(String phone) =>
    Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
