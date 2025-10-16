import 'package:flutter/material.dart';

class DialogUtils {
  static void showLoadingDialog(BuildContext context, String message) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Align(
        alignment: Alignment.bottomCenter, // bottom middle
        child: Padding(
          padding: const EdgeInsets.only(bottom: 40), // lift slightly up
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // CircularProgressIndicator(
              //   color: colorScheme.secondary, // use theme primary color
              // ),
              // const SizedBox(height: 16),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.secondary, // themed text color
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none, // no underline
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
