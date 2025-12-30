import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Profile extends StatefulWidget {
  final User user;
  const Profile({super.key, required this.user});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final photo = user.photoURL;
    final name = (user.displayName ?? 'No name').trim();
    final email = (user.email ?? '').trim();
    return Scaffold(
      backgroundColor: const Color(0xFF091C14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF091C14),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        bottom: false,
          child: Column(
            children: [
              Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: (photo != null && photo.isNotEmpty)
                        ? NetworkImage(photo)
                        : null,
                    child: (photo == null || photo.isEmpty)
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(name, style: const TextStyle(color: Colors.white)),
                  if (email.isNotEmpty)
                    Text(email, style: const TextStyle(color: Colors.white70)),
                ],
              ),
              Padding (padding : EdgeInsets.all(5)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFF1F3D2B),
                            Color(0xFF091C14),
                          ],
                          radius: 0.8,
                        ),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/Message.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding (padding : EdgeInsets.all(10)),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFF1F3D2B),
                            Color(0xFF091C14),
                          ],
                          radius: 0.8,
                        ),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/cam.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding (padding : EdgeInsets.all(10)),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFF1F3D2B),
                            Color(0xFF091C14),
                          ],
                          radius: 0.8,
                        ),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/Call.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding (padding : EdgeInsets.all(10)),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFF1F3D2B),
                            Color(0xFF091C14),
                          ],
                          radius: 0.8,
                        ),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/More.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  )
                ],
              ),
              Padding (padding : EdgeInsets.all(10)),
              Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(35),
                          topRight: Radius.circular(35),
                        )
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding (padding : EdgeInsets.all(1)),
                        Container(
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "Display Name",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w100,
                                ),
                              ),
                              Padding (padding : EdgeInsets.all(1)),
                              Text(
                                "Jhon Abraham",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            ],
                          ),
                        ),
                        Padding (padding : EdgeInsets.all(1)),
                        Container(
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "Email Address",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w100,
                                ),
                              ),
                              Padding (padding : EdgeInsets.all(1)),
                              Text(
                                "jhonabraham20@gmail.com",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            ],
                          ),
                        ),
                        Padding (padding : EdgeInsets.all(2)),
                        Container(
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "Address",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w100,
                                ),
                              ),
                              Padding (padding : EdgeInsets.all(1)),
                              Text(
                                "33 street west subidbazar,sylhet",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            ],
                          ),
                        ),
                        Padding (padding : EdgeInsets.all(5)),
                        Container(
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "phone number",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w100,
                                ),
                              ),
                              Padding (padding : EdgeInsets.all(1)),
                              Text(
                                "(320) 555-0104",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            ],
                          ),
                        ),
                        Padding (padding: EdgeInsets.all(5)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Media Shared",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {},
                              child: const Text(
                                "View All",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF2D9C84),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding (padding : EdgeInsets.all(5)),
                        Row(
                          children: [
                            Padding (padding : EdgeInsets.all(5)),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 76,
                                height: 76,
                                color: const Color(0xFFF2F2F2),
                                child: Image.asset(
                                  'assets/images/traicam.png',
                                ),
                              ),
                            ),
                            Padding (padding : EdgeInsets.all(5)),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 76,
                                height: 76,
                                color: const Color(0xFFF2F2F2),
                                child: Image.asset(
                                  'assets/images/Quayvideo.png',
                                ),
                              ),
                            ),
                            Padding (padding : EdgeInsets.all(5)),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 76,
                                height: 76,
                                color: const Color(0xFFF2F2F2),
                                child: Image.asset(
                                  'assets/images/traicam.png',
                                ),
                              ),
                            ),
                            Padding (padding : EdgeInsets.all(5)),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 76,
                                height: 76,
                                color: const Color(0xFFF2F2F2),
                                child: Image.asset(
                                  'assets/images/traicam.png',
                                ),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  )
              ),
            ],
          ),
        ),
      );
  }
}
