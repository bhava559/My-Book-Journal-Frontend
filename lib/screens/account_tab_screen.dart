import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import 'admin_book_crud_screen.dart';
import 'login_screen.dart';

class AccountTabScreen extends StatefulWidget {
  AccountTabScreen({
    super.key,
    this.userName,
    this.userEmail,
    this.userRole,
    this.imageUrl,
  });

  String? userName;
  String? userEmail;
  String? userRole;
  String? imageUrl;

  @override
  State<AccountTabScreen> createState() => _AccountTabScreenState();
}

class _AccountTabScreenState extends State<AccountTabScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(),
      body: getBody(),
    );
  }

  AppBar getAppBar() {
    return AppBar(
      title: const Text('Account'),
    );
  }

  Widget getBody() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            getProfileImage(),
            const SizedBox(height: 20),
            Text(
              widget.userName ?? '',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.userEmail ?? '',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 30),
            getAdminButton(),
            const SizedBox(height: 20),
            getLogoutButton(),
          ],
        ),
      ),
    );
  }

  Widget getProfileImage() {
    if (widget.imageUrl != null && widget.imageUrl != '') {
      return CircleAvatar(
        radius: 50,
        backgroundImage: NetworkImage(widget.imageUrl!),
      );
    }

    return CircleAvatar(
      radius: 50,
      backgroundColor: Colors.grey.shade300,
      child: const Icon(Icons.person, size: 50, color: Color(0xFF374151)),
    );
  }

  Widget getAdminButton() {
    if (widget.userRole == 'admin') {
      return ElevatedButton(
        onPressed: showAdminAction,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(
            color: Color(0xFF374151),
          ),
        ),
        child: const Text(
          'Admin',
          style: TextStyle(
            color: Color(0xFF374151),
          ),
        ),
      );
    }

    return const SizedBox();
  }

  void showAdminAction() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminBookCrudScreen(),
      ),
    );
  }

  Widget getLogoutButton() {
    return ElevatedButton.icon(
      onPressed: handleLogout,
      icon: const Icon(Icons.logout),
      label: const Text('Logout'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF374151),
        foregroundColor: Colors.white,
      ),
    );
  }

  void handleLogout() async {
    await FirebaseService.signOut();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) {
          return const LoginScreen();
        },
      ),
    );
  }
}
