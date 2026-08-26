import 'package:flutter/material.dart';
import '../utils/services/storage_service.dart';
import 'login_screen.dart';
import '../widgets/passphrase_generator_dialog.dart';

class CreatePasswordScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const CreatePasswordScreen({super.key, required this.onToggleTheme});

  @override
  State<CreatePasswordScreen> createState() => CreatePasswordScreenState();
}

class CreatePasswordScreenState extends State<CreatePasswordScreen> {
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  final scrollController = ScrollController();
  final passwordFocus = FocusNode();
  final confirmFocus = FocusNode();
  final passwordFieldKey = GlobalKey();
  bool obscure1 = true;
  bool obscure2 = true;
  String? error;

  @override
  void initState() {
    super.initState();
    passwordFocus.addListener(handleFocusChange);
    confirmFocus.addListener(handleFocusChange);
  }

  void handleFocusChange() {
    if (passwordFocus.hasFocus || confirmFocus.hasFocus) {
      scrollToFirstField();
    }
  }

  void openPassphraseGenerator() {
    FocusScope.of(context).unfocus();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return const PassphraseGeneratorDialog();
      },
    );
  }

  void scrollToFirstField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = passwordFieldKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });

    Future.delayed(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final ctx = passwordFieldKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> create() async {
    final p1 = passwordController.text;
    final p2 = confirmController.text;

    if (p1.length < 12) {
      setState(() => error = 'Minimum 12 characters');
      return;
    }
    if (p1 != p2) {
      setState(() => error = 'Passwords do not match');
      return;
    }

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Warning'),
        content: const Text('I agree that I have copied my password and saved it. If I forget it beyond this point, I can never reset it and recover my data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('I Agree')),
        ],
      ),
    );

    if (confirm != true) return;

    if (!mounted) return;
    final navigator = Navigator.of(context);
    await Storage.saveMasterPassword(p1);
    if (!mounted) return;
    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginScreen(onToggleTheme: widget.onToggleTheme),
      ),
    );
  }

  @override
  void dispose() {
    passwordController.dispose();
    confirmController.dispose();
    scrollController.dispose();
    passwordFocus.dispose();
    confirmFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Register Your Password'), scrolledUnderElevation: 0),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight, maxWidth: 600),
                child: Column(mainAxisAlignment: keyboardOpen ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/icon/icon.png', width: 100, height: 100),
                    const SizedBox(height: 12),
                    const Text('Your Credentials, Your Device. \nPrivacy meets Convenience.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 10),
                    const Text('This password will be used to keep your vault data encrypted, unreadable and completely local.\nIf you forget it, there is no way to recover your data.\nThe safety of YOUR data is YOUR responsibility.', textAlign: TextAlign.center, style: TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6)),
                      ),
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.lightbulb_outline_rounded, size: 20, color: theme.colorScheme.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('Need a memorable, strong password?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: theme.colorScheme.onSurface),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Use our passphrase generator to create random multi-word passwords that are easy to remember and highly secure.', style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurfaceVariant, height: 1.35)),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: openPassphraseGenerator,
                                icon: const Icon(Icons.lock_reset, size: 18),
                                label: const Text('Generate Passphrase'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      key: passwordFieldKey,
                      focusNode: passwordFocus,
                      controller: passwordController,
                      obscureText: obscure1,
                      onSubmitted: (_) => create(),
                      decoration: InputDecoration(
                        labelText: 'Master Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscure1 ? Icons.visibility_off : Icons.visibility),
                          tooltip: obscure1 ? 'Show Password' : 'Hide Password',
                          onPressed: () => setState(() => obscure1 = !obscure1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      focusNode: confirmFocus,
                      controller: confirmController,
                      obscureText: obscure2,
                      onSubmitted: (_) => create(),
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscure2 ? Icons.visibility_off : Icons.visibility),
                          tooltip: obscure2 ? 'Show Password' : 'Hide Password',
                          onPressed: () => setState(() => obscure2 = !obscure2),
                        ),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: create,
                        child: const Text('Create'),                     
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}