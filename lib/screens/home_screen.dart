import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import 'account_tab_screen.dart';
import 'book_tab_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({
    super.key,
    this.userName,
    this.userEmail,
    this.userRole,
    this.userId,
    this.imageUrl,
  });

  String? userName;
  String? userEmail;
  String? userRole;
  String? userId;
  String? imageUrl;

  @override
  State<HomeScreen> createState() {
    return _HomeScreenState();
  }
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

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

  void updateIndex(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: getBody(),
      bottomNavigationBar: getBottomNavBar(),
    );
  }

  Widget getBody() {
    if (selectedIndex == 0) {
      return BookTabScreen(userId: widget.userId);
    }

    return AccountTabScreen(
      userName: widget.userName,
      userEmail: widget.userEmail,
      userRole: widget.userRole,
      imageUrl: widget.imageUrl,
    );
  }

  Widget getBottomNavBar() {
    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: updateIndex,
      selectedItemColor: Theme.of(context).colorScheme.primary, // Use theme primary color for selected items
      unselectedItemColor: Theme.of(context)
          .colorScheme
          .onSurface
          .withOpacity(0.6), // Use theme onSurface with opacity for unselected items
      items: [
        BottomNavigationBarItem(
          icon: Icon(
            Icons.book,
            color: selectedIndex == 0
                ? Theme.of(context).colorScheme.primary // Use theme primary color for selected
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withOpacity(0.6), // Use theme onSurface with opacity for unselected
          ),
          label: 'Books',
        ),
        BottomNavigationBarItem(
          icon: Icon(
            Icons.person,
            color: selectedIndex == 1
                ? Theme.of(context).colorScheme.primary // Use theme primary color for selected
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withOpacity(0.6), // Use theme onSurface with opacity for unselected
          ),
          label: 'Account',
        ),
      ],
    );
  }
}
