import 'package:flutter/material.dart';
import '../models/response_model.dart';
import '../services/firebase_service.dart';
import '../services/api_service.dart';
import 'home_screen.dart';
import '../models/book_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String userName = '';
  String userEmail = '';
  String userRole = '';
  String userId = '';
  String imageUrl = '';

  void handleLogin() async {
    Map<String, String>? user = await FirebaseService.signInWithGoogle();

    if (user != null) {
      userName = user['name'] ?? '';
      userEmail = user['email'] ?? '';
      imageUrl = user['image'] ?? '';

      ResponseModel response = await ApiService.sendUserData(userEmail, userName, imageUrl);

      if (response.success == true) {
        Map data = {};

        if (response.data is Map) {
          data = response.data;
        }

        if (data.containsKey('userId')) {
          userId = data['userId'] ?? '';
        }

        if (data.containsKey('roleArray')) {
          List roleList = data['roleArray'] ?? [];

          if (roleList.contains('admin')) {
            userRole = 'admin';
          }
          if (!roleList.contains('admin')) {
            userRole = 'user';
          }
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(
              userName: userName,
              userEmail: userEmail,
              userRole: userRole,
              userId: userId,
              imageUrl: imageUrl,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: getBody(),
    );
  }

  Widget getBody() {
    return Container(
      color: Theme.of(context).colorScheme.surface, // Use theme background color
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface, // Use theme surface color
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08), // Use theme onSurface with opacity
                blurRadius: 24,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'BOOK JOURNAL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary, // Use theme primary color
                  foregroundColor: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.login,
                      size: 18,
                      color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Sign in with Google',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
