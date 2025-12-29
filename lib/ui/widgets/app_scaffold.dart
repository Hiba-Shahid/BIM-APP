import 'package:flutter/material.dart';

/// Lightweight Scaffold wrapper to standardize AppBar styling across the app.
class AppScaffold extends StatelessWidget {
  final String? title;
  final Widget? leading;
  final List<Widget>? actions;
  final Widget body;
  final Widget? bottom;

  const AppScaffold({
    super.key,
    this.title,
    this.leading,
    this.actions,
    required this.body,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        leading: leading,
        title: title != null
            ? Text(
                title!,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              )
            : null,
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        actions: actions,
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: bottom,
    );
  }
}
