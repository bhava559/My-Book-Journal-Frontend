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
      title: Text(
        'Account',
        style: TextStyle(
          fontSize: 20, // Preserve original size (default AppBar title size)
          fontWeight: FontWeight.bold, // Preserve default AppBar title style
          color: Theme.of(context).appBarTheme.foregroundColor, // Use theme foreground color
        ),
      ),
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
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onBackground, // Use theme onBackground color
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.userEmail ?? '',
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface, // Use theme onSurface color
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
      backgroundColor: Theme.of(context).colorScheme.surfaceVariant, // Use theme surface variant
      child: Icon(
        Icons.person,
        size: 50,
        color: Theme.of(context).colorScheme.primary, // Use theme primary color
      ),
    );
  }

  Widget getAdminButton() {
    if (widget.userRole == 'admin') {
      return ElevatedButton(
        onPressed: showAdminAction,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.surface, // Use theme surface color
          side: BorderSide(
            color: Theme.of(context).colorScheme.primary, // Use theme primary color
          ),
        ),
        child: Text(
          'Admin',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary, // Use theme primary color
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
      icon: Icon(
        Icons.logout,
        color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
      ),
      label: Text(
        'Logout',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary, // Use theme primary color
        foregroundColor: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary color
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
