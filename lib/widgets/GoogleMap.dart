// import 'package:url_launcher/url_launcher.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:flutter/material.dart';
//
// Future<void> _openGoogleMapsWithCurrentLocation() async {
//   // 1. Xin quyền location
//   LocationPermission permission = await Geolocator.checkPermission();
//   if (permission == LocationPermission.denied) {
//     permission = await Geolocator.requestPermission();
//   }
//
//   if (permission == LocationPermission.denied ||
//       permission == LocationPermission.deniedForever) {
//     debugPrint('Không có quyền truy cập vị trí');
//     return;
//   }
//
//   // 2. Lấy vị trí hiện tại
//   final position = await Geolocator.getCurrentPosition(
//     desiredAccuracy: LocationAccuracy.high,
//   );
//
//   final lat = position.latitude;
//   final lng = position.longitude;
//
//   // 3. Tạo URL Google Maps
//   final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
//
//   // 4. Mở Google Maps (app hoặc trình duyệt)
//   if (await canLaunchUrl(uri)) {
//     await launchUrl(uri, mode: LaunchMode.externalApplication);
//   } else {
//     debugPrint(' Không mở được Google Maps');
//   }
// }
