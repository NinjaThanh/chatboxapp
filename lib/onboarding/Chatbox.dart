import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

import 'package:chatboxapp/home/home.dart';
import 'package:chatboxapp/login/Login.dart';
import 'package:chatboxapp/chatbox_them/them.dart';

class Chatbox extends StatefulWidget {
  const Chatbox({super.key});

  @override
  State<Chatbox> createState() => _ChatboxState();
}

class _ChatboxState extends State<Chatbox> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = _auth.currentUser;
      if (user != null) {
        // Đảm bảo có doc trong Firestore rồi mới vào Home
        _saveUserToFirestore(
          user,
          provider: user.providerData.isNotEmpty
              ? user.providerData.first.providerId
              : 'unknown',
        ).then((_) {
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => Home(user: user)),
          );
        });
      }
    });
  }

  /// ================== LƯU USER LÊN FIRESTORE ==================
  Future<void> _saveUserToFirestore(
      User user, {
        required String provider,
      }) async {
    final userDoc =
    FirebaseFirestore.instance.collection('users').doc(user.uid);

    await userDoc.set({
      'displayName': user.displayName ?? '',
      'email': user.email ?? '',
      'photoURL': user.photoURL ?? '',
      'provider': provider,
      'status': 'Hey there! I am using Chatbox 👋',
      'lastSeen': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)); // merge để không ghi đè field cũ
  }

  // ================== GOOGLE ==================
  Future<void> _loginWithGoogle() async {
    try {
      setState(() => _isLoading = true);

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return; // user cancel
      }

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        _showError('Login Google failed', 'User is null');
        return;
      }

      // 🔥 Lưu thông tin lên Firestore
      await _saveUserToFirestore(user, provider: 'google');

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Home(user: user),
        ),
      );
    } catch (e, st) {
      debugPrint('Google sign-in error: $e\n$st');
      _showError('Login Google failed', e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ================== FACEBOOK ==================
  Future<void> _loginWithFacebook() async {
    try {
      setState(() => _isLoading = true);

      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      switch (result.status) {
        case LoginStatus.success:
          final AccessToken accessToken = result.accessToken!;
          debugPrint("FACEBOOK TOKEN: ${accessToken.tokenString}");

          final userData = await FacebookAuth.instance.getUserData(
            fields: "email,name,picture.width(200)",
          );
          debugPrint("FACEBOOK USER DATA: $userData");

          final credential =
          FacebookAuthProvider.credential(accessToken.tokenString);

          final userCredential =
          await _auth.signInWithCredential(credential);
          final user = userCredential.user;

          if (user == null) {
            _showError('Login Facebook failed', 'User is null');
            break;
          }

          // 🔥 Lưu Firestore
          await _saveUserToFirestore(user, provider: 'facebook');

          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => Home(user: user),
            ),
          );
          break;

        case LoginStatus.cancelled:
          debugPrint('Người dùng bấm cancel login Facebook.');
          break;

        case LoginStatus.failed:
          _showError("Login Facebook Failed", result.message ?? "Unknown");
          break;

        case LoginStatus.operationInProgress:
          debugPrint('Facebook login đang chạy...');
          break;
      }
    } catch (e, st) {
      debugPrint('Facebook sign-in error: $e\n$st');
      _showError("Error", e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ================== APPLE ==================
  Future<void> _loginWithApple() async {
    if (!(Platform.isIOS || Platform.isMacOS)) {
      _showError(
        'Không hỗ trợ',
        'Apple Sign-In chỉ khả dụng trên iOS hoặc macOS.',
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
      );

      final userCredential =
      await _auth.signInWithCredential(oauthCredential);
      final user = userCredential.user;

      if (user == null) {
        _showError('Login Apple failed', 'User is null');
        return;
      }

      // 🔥 Lưu Firestore
      await _saveUserToFirestore(user, provider: 'apple');

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Home(user: user),
        ),
      );
    } catch (e, st) {
      debugPrint('Apple sign-in error: $e\n$st');
      _showError('Login Apple failed', e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  // ================== DIALOG LỖI ==================
  void _showError(String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  // ================== UI ==================
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Stack(
        children: [
          Scaffold(
            backgroundColor: const Color(0xFF1A1A1A),
            body: Stack(
              children: [
                Positioned(
                  top: -(w / 3),
                  right: 50,
                  child: Transform.rotate(
                    angle: 50 * 3.14 / 180,
                    child: Container(
                      height: w * 1.5,
                      width: w / 5 * 3,
                      decoration: BoxDecoration(
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(200),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 100,
                            spreadRadius: 10,
                            color:Color(0xFF43116A).withOpacity(0.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(5.0),
                  child: Column(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 20),
                            Align(
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Image.asset(
                                  'assets/images/Cchatbox.png',
                                  fit: BoxFit.fitHeight,
                                ),
                              ),
                            ),
                            Padding(padding: 
                                EdgeInsets.all(5.0)),
                            const Text(
                              'Connect',
                              style: TextStyle(
                                fontSize: 60,
                                color: Color(0xFFFFFFFF),
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const Text(
                              'friends',
                              style: TextStyle(
                                fontSize: 60,
                                color: Color(0xFFFFFFFF),
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const Text(
                              'easily &',
                              style: TextStyle(
                                fontSize: 60,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFFFFFFF),
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const Text(
                              'quickly',
                              style: TextStyle(
                                fontSize: 60,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFFFFFFF),
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Our chat app is the perfect way to stay\n'
                                  'connected with friends and family.\n',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                color: Color(0xB9C1C1BE),
                                decoration: TextDecoration.none,
                              ),
                            ),
                            Padding(padding: EdgeInsets.all(2.0)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SocialLoginButton(
                                  image: "assets/icons/Facebook.svg",
                                  color: const Color(0xFF0288D1),
                                  onTap:
                                  _isLoading ? null : _loginWithFacebook,
                                ),
                                const SizedBox(width: 16),
                                SocialLoginButton(
                                  image: "assets/icons/Google.svg",
                                  color: const Color(0xFFE6A19F),
                                  onTap:
                                  _isLoading ? null : _loginWithGoogle,
                                ),
                                const SizedBox(width: 16),
                                SocialLoginButton(
                                  image: "assets/icons/Apple.svg",
                                  color: const Color(0xFF1A1A1A),
                                  onTap: _isLoading ? null : _loginWithApple,
                                ),
                              ],
                            ),
                            Padding(padding: EdgeInsets.all(24.0)),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: Color(0xFFD6E4E0),
                                    thickness: 1,
                                  ),
                                ),
                                Padding(
                                  padding:
                                  EdgeInsets.symmetric(horizontal:5.0),
                                  child: Text(
                                    'OR',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFFD6E4E0),
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: Color(0xFFD6E4E0),
                                    thickness: 1,
                                  ),
                                ),
                              ],
                            ),
                            Padding(padding: EdgeInsets.all(8.0)),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed:
                                _isLoading ? null : _loginWithGoogle,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                  ChatboxCourseAppTheme.themWhite,
                                ),
                                child: const Text(
                                  'Sign up with Google',
                                  style: TextStyle(
                                    color: ChatboxCourseAppTheme
                                        .ThembackgroundDark,
                                    decoration: TextDecoration.none,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            Padding(padding: EdgeInsets.all(8.0)),
                            Padding(
                              padding: const EdgeInsets.all(38.0),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const Login(),
                                    ),
                                  );
                                },
                                child: const Center(
                                  child: Text(
                                    'Existing account? Login',
                                    style: TextStyle(
                                      color:
                                      ChatboxCourseAppTheme.themWhite,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
class SocialLoginButton extends StatelessWidget {
  final String image;
  final Color color;
  final VoidCallback? onTap;
  const SocialLoginButton({
    super.key,
    required this.image,
    required this.color,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: SvgPicture.asset(
          image,
          width: 28,
          height: 28,
        ),
      ),
    );
  }
}
