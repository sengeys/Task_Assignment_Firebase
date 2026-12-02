import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../core/input_styles.dart';
import '../widgets/dialogs.dart';

class MyAccountScreen extends StatefulWidget {
  const MyAccountScreen({super.key});

  @override
  State<MyAccountScreen> createState() => _MyAccountScreenState();
}

class _MyAccountScreenState extends State<MyAccountScreen> {
  final _displayNameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _currentPasswordFocusNode = FocusNode();
  final _newPasswordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();
  bool _isSavingName = false;
  bool _isChangingPassword = false;
  bool _isEditing = false;
  late String _savedDisplayName;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _savedDisplayName =
        FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    _displayNameController.text = _savedDisplayName;
    _currentPasswordFocusNode.addListener(_onPasswordFocusChanged);
    _newPasswordFocusNode.addListener(_onPasswordFocusChanged);
    _confirmPasswordFocusNode.addListener(_onPasswordFocusChanged);
  }

  void _onPasswordFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _currentPasswordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    _newPasswordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    _confirmPasswordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _toggleEditing() {
    if (_isEditing) {
      _displayNameController.text = _savedDisplayName;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _obscureCurrentPassword = true;
      _obscureNewPassword = true;
      _obscureConfirmPassword = true;
    }
    setState(() => _isEditing = !_isEditing);
  }

  InputDecoration _passwordDecoration(
    String label,
    bool obscureText,
    bool showVisibility,
    VoidCallback onToggleVisibility,
  ) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      suffixIcon: showVisibility
          ? IconButton(
              tooltip: obscureText ? 'បង្ហាញពាក្យសម្ងាត់' : 'លាក់ពាក្យសម្ងាត់',
              icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
              onPressed: onToggleVisibility,
            )
          : null,
    );
  }

  Future<void> _saveDisplayName() async {
    final user = FirebaseAuth.instance.currentUser;
    final name = _displayNameController.text.trim();
    if (user == null) {
      showSnack(context, 'មិនអាចរកឃើញគណនីដែលបានចូលទេ។');
      return;
    }
    if (name.isEmpty) {
      showSnack(context, 'សូមបញ្ចូលឈ្មោះជាមុនសិន។');
      return;
    }
    if (name == _savedDisplayName) {
      showSnack(context, 'ឈ្មោះមិនមានការផ្លាស់ប្ដូរទេ។');
      return;
    }

    setState(() => _isSavingName = true);
    try {
      await user.updateDisplayName(name);
      if (!mounted) return;
      setState(() => _savedDisplayName = name);
      showSnack(context, 'បានប្ដូរឈ្មោះគណនីរួចរាល់។');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'network-request-failed' => 'សូមពិនិត្យការតភ្ជាប់អ៊ីនធឺណិត។',
        'too-many-requests' => 'សូមព្យាយាមម្ដងទៀតនៅពេលក្រោយ។',
        _ => 'មិនអាចប្ដូរឈ្មោះគណនីបានទេ (${error.code})',
      };
      showSnack(context, message);
    } finally {
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  Future<void> _changePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      showSnack(context, 'គណនីនេះមិនមានអ៊ីមែលសម្រាប់ប្ដូរពាក្យសម្ងាត់ទេ។');
      return;
    }
    if (!user.providerData.any(
      (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
    )) {
      showSnack(
        context,
        'គណនីនេះមិនប្រើការចូលដោយអ៊ីមែល និងពាក្យសម្ងាត់ទេ។',
      );
      return;
    }

    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    if (currentPassword.isEmpty) {
      showSnack(context, 'សូមបញ្ចូលពាក្យសម្ងាត់បច្ចុប្បន្ន។');
      return;
    }
    if (newPassword.length < 6) {
      showSnack(context, 'ពាក្យសម្ងាត់ថ្មីត្រូវមានយ៉ាងតិច ៦ តួអក្សរ។');
      return;
    }
    if (newPassword != _confirmPasswordController.text) {
      showSnack(context, 'ពាក្យសម្ងាត់ថ្មី និងការបញ្ជាក់មិនត្រូវគ្នាទេ។');
      return;
    }
    if (currentPassword == newPassword) {
      showSnack(context, 'ពាក្យសម្ងាត់ថ្មីត្រូវខុសពីពាក្យសម្ងាត់បច្ចុប្បន្ន។');
      return;
    }

    setState(() => _isChangingPassword = true);
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      showSnack(context, 'បានប្ដូរពាក្យសម្ងាត់រួចរាល់។');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'wrong-password' ||
        'invalid-credential' =>
          'ពាក្យសម្ងាត់បច្ចុប្បន្នមិនត្រឹមត្រូវទេ។',
        'weak-password' => 'ពាក្យសម្ងាត់ថ្មីមិនមានសុវត្ថិភាពគ្រប់គ្រាន់ទេ។',
        'requires-recent-login' =>
          'សូមចេញពីគណនី រួចចូលម្ដងទៀត មុនពេលប្ដូរពាក្យសម្ងាត់។',
        'network-request-failed' => 'សូមពិនិត្យការតភ្ជាប់អ៊ីនធឺណិត។',
        'too-many-requests' => 'សូមព្យាយាមម្ដងទៀតនៅពេលក្រោយ។',
        _ => 'មិនអាចប្ដូរពាក្យសម្ងាត់បានទេ (${error.code})',
      };
      showSnack(context, message);
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = _displayNameController.text.trim();
    final newPassword = _newPasswordController.text;
    final canSaveName = name.isNotEmpty && name != _savedDisplayName;
    final canChangePassword = _currentPasswordController.text.isNotEmpty &&
        newPassword.length >= 6 &&
        newPassword == _confirmPasswordController.text;
    final hasUnsavedChanges = name != _savedDisplayName ||
        _currentPasswordController.text.isNotEmpty ||
        newPassword.isNotEmpty ||
        _confirmPasswordController.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Account'),
        actions: [
          IconButton(
            tooltip: !_isEditing
                ? 'កែប្រែព័ត៌មានគណនី'
                : hasUnsavedChanges
                    ? 'បោះបង់ការកែប្រែ'
                    : 'បញ្ចប់ការកែប្រែ',
            icon: Icon(
              !_isEditing
                  ? Icons.edit_outlined
                  : hasUnsavedChanges
                      ? Icons.close
                      : Icons.check,
            ),
            onPressed:
                _isSavingName || _isChangingPassword ? null : _toggleEditing,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ព័ត៌មានគណនី',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('អ៊ីមែល'),
                    subtitle: Text(user?.email ?? 'មិនមានអ៊ីមែល'),
                  ),
                  const SizedBox(height: 8),
                  AppInputFocusGlow(
                    child: TextField(
                      controller: _displayNameController,
                      enabled: _isEditing,
                      onTapOutside: unfocusOnTapOutside,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'ឈ្មោះបង្ហាញ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed:
                          _isSavingName || _isChangingPassword || !canSaveName
                              ? null
                              : _saveDisplayName,
                      child: _isSavingName
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('រក្សាទុកឈ្មោះ'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ប្ដូរពាក្យសម្ងាត់',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (_isEditing) ...[
                    AppInputFocusGlow(
                      child: TextField(
                        controller: _currentPasswordController,
                        focusNode: _currentPasswordFocusNode,
                        obscureText: _obscureCurrentPassword,
                        autofillHints: const [AutofillHints.password],
                        onTapOutside: unfocusOnTapOutside,
                        onChanged: (_) => setState(() {}),
                        decoration: _passwordDecoration(
                          'ពាក្យសម្ងាត់បច្ចុប្បន្ន',
                          _obscureCurrentPassword,
                          _currentPasswordFocusNode.hasFocus,
                          () => setState(
                            () => _obscureCurrentPassword =
                                !_obscureCurrentPassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppInputFocusGlow(
                      child: TextField(
                        controller: _newPasswordController,
                        focusNode: _newPasswordFocusNode,
                        obscureText: _obscureNewPassword,
                        autofillHints: const [AutofillHints.newPassword],
                        onTapOutside: unfocusOnTapOutside,
                        onChanged: (_) => setState(() {}),
                        decoration: _passwordDecoration(
                          'ពាក្យសម្ងាត់ថ្មី',
                          _obscureNewPassword,
                          _newPasswordFocusNode.hasFocus,
                          () => setState(
                            () => _obscureNewPassword = !_obscureNewPassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppInputFocusGlow(
                      child: TextField(
                        controller: _confirmPasswordController,
                        focusNode: _confirmPasswordFocusNode,
                        obscureText: _obscureConfirmPassword,
                        onSubmitted: (_) =>
                            _isChangingPassword ? null : _changePassword(),
                        onTapOutside: unfocusOnTapOutside,
                        onChanged: (_) => setState(() {}),
                        decoration: _passwordDecoration(
                          'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
                          _obscureConfirmPassword,
                          _confirmPasswordFocusNode.hasFocus,
                          () => setState(
                            () => _obscureConfirmPassword =
                                !_obscureConfirmPassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _isChangingPassword ||
                              _isSavingName ||
                              !canChangePassword
                          ? null
                          : _changePassword,
                      icon: _isChangingPassword
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.lock_reset),
                      label: const Text('ប្ដូរពាក្យសម្ងាត់'),
                    ),
                  ] else
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'ពាក្យសម្ងាត់',
                        border: OutlineInputBorder(),
                        enabled: false,
                      ),
                      child: Text(
                        '••••••••',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.38),
                            ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
