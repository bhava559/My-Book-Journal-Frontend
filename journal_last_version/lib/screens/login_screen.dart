import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:journal/screens/record_screen_ui.dart';

import '../models/response_model.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import '../utils/dialog_utils.dart';
import 'record_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isLoading = false;

  String userId = '';
  String userEmail = '';
  String? displayName;
  String? photoURL;

  void handleLogin() async {
    DialogUtils.showLoadingDialog(context, 'Signing in with Google...');

    Map<String, String>? user = await FirebaseService.signInWithGoogle();

    if (user != null) {
      displayName = user['name'] ?? '';
      userEmail = user['email'] ?? '';
      photoURL = user['image'] ?? '';

      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        // CircularProgressIndicator(
        //   color: Theme.of(context).color.secondary, // use theme primary color
        // );
        Navigator.pop(context);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => RecorderScreenUi(
              displayName: displayName,
              email: userEmail,
              photoUrl: photoURL,
            ),
          ),
        );

        userEmail = firebaseUser.email ?? '';
        displayName = firebaseUser.displayName;
        photoURL = firebaseUser.photoURL;
        print(await firebaseUser.getIdToken());
        print(firebaseUser.refreshToken);

        ResponseModel response = await ApiService.sendUserData(
          email: userEmail,
          displayName: firebaseUser.displayName,
          photoURL: firebaseUser.photoURL,
        );

        if (response.success == true && response.data is Map) {
          final data = response.data as Map;
          setState(() {
            userId = data['userId'] ?? '';
            displayName = data['displayName'] ?? firebaseUser.displayName;
            photoURL = data['photoURL'] ?? firebaseUser.photoURL;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface, //Color(0xFFf6fff6), //colorScheme.surface,
      body: SafeArea(
          child: isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: colorScheme.primary,
                  ),
                )
              : _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: colorScheme.onPrimary,
            borderRadius: BorderRadius.circular(16),
            // boxShadow: [
            //   // Adaptive shadow based on theme
            //   BoxShadow(
            //     color: isDark ? colorScheme.secondaryContainer.withOpacity(0.5) : colorScheme.shadow.withOpacity(0.4),
            //     blurRadius: isDark ? 15.0 : 25.0,
            //     spreadRadius: isDark ? -5.0 : 2.0,
            //     offset: const Offset(0, 0),
            //   ),
            //   // Side glow effect for dramatic look
            //   BoxShadow(
            //     color: colorScheme.primary.withOpacity(isDark ? 0.2 : 0.1),
            //     blurRadius: 25.0,
            //     spreadRadius: -15.0,
            //     offset: const Offset(15, 0),
            //   ),
            //   BoxShadow(
            //     color: colorScheme.primary.withOpacity(isDark ? 0.2 : 0.1),
            //     blurRadius: 25.0,
            //     spreadRadius: -15.0,
            //     offset: const Offset(-15, 0),
            //   ),
            // ],
            border: isDark
                ? Border.all(
                    color: colorScheme.outline.withOpacity(0.3),
                    width: 1,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildTitle(context),
              const SizedBox(height: 40),
              _buildLoginButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        // App icon or logo placeholder
        Container(
          width: 80,
          height: 80,
          // decoration: BoxDecoration(
          //   color: Colors.white,
          //   shape: BoxShape.circle,
          // ),
          child: Image.asset(
            'assets/images/android/play_store_512.png', // Path to your asset image
            width: 80,
            height: 80,
            fit: BoxFit.cover, // Use BoxFit.cover or BoxFit.contain based on preference
            // Optional: Apply tint if needed
            // color: Color(0xFF1A3B1F),
          ),
        ),
        // Container(
        //   width: 80,
        //   height: 80,
        //   decoration: BoxDecoration(
        //     color: colorScheme.secondaryContainer,
        //     shape: BoxShape.circle,
        //   ),
        //   child: Icon(
        //     Icons.mic,
        //     size: 40,
        //     color: Color(0xFF1A3B1F), //colorScheme.onPrimaryContainer,
        //   ),
        // ),
        const SizedBox(height: 24),
        Text(
          'VOICE RECORDER',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Capture your thoughts with ease',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: handleLogin,
        // icon: Container(
        //   width: 20,
        //   height: 20,
        //   decoration: BoxDecoration(
        //     color: Colors.white,
        //     borderRadius: BorderRadius.circular(4),
        //   ),
        //   child: const Icon(
        //     Icons.g_mobiledata,
        //     size: 16,
        //     color: Colors.blue,
        //   ),
        // ),
        label: const Text('Sign in with Google'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          backgroundColor: colorScheme.secondary,
          foregroundColor: colorScheme.onSecondary,
        ),
      ),
    );
  }
}
