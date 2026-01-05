import 'package:dashfindai/UI/Edit_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _isDark = false;
  bool _isLoadingSignOut = false;

  final _tileStyle = const TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

  Future<void> _signOut() async {
    setState(() => _isLoadingSignOut = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out')),
      );

      // Replace with your login route / widget
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign out failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoadingSignOut = false);
    }
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: Colors.black87),
      ),
      title: Text(title, style: _tileStyle),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: trailing ?? const Icon(Icons.chevron_right),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),

            // Content card
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                  child: Column(
                    children: [
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 2,
                        child: Column(
                          children: [
                            _buildListTile(
                              icon: Icons.tune_rounded,
                              title: 'How To Use',
                              subtitle: 'Quick tips & guide',
                              onTap: () {
                                // Implement behavior in-place or show modal
                                showModalBottomSheet(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                  ),
                                  builder: (_) => Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text('How to use', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                        SizedBox(height: 8),
                                        Text('• Tip 1\n• Tip 2\n• Tip 3'),
                                        SizedBox(height: 16),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1),
                            _buildListTile(
                              icon: Icons.shield_outlined,
                              title: 'Privacy',
                              subtitle: 'Privacy settings',
                              onTap: () {
                                // open privacy
                              },
                            ),
                            const Divider(height: 1),
                            _buildListTile(
                              icon: Icons.person_outline,
                              title: 'Account',
                              subtitle: 'Profile & personal info',
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                                );
                              },
                            ),
                            const Divider(height: 1),
                            _buildListTile(
                              icon: Icons.lock_outline,
                              title: 'Security',
                              subtitle: 'Password, 2FA',
                              onTap: () {
                                // open security
                              },
                            ),
                            const Divider(height: 1),
                            _buildListTile(
                              icon: Icons.palette_outlined,
                              title: 'Theme',
                              subtitle: _isDark ? 'Dark' : 'Light',
                              trailing: Switch(
                                value: _isDark,
                                onChanged: (v) {
                                  setState(() => _isDark = v);
                                  // Optionally call your app-level theme change handler
                                },
                              ),
                              onTap: null,
                            ),
                            const Divider(height: 1),
                            _buildListTile(
                              icon: Icons.info_outline,
                              title: 'About',
                              subtitle: 'Version & info',
                              onTap: () {
                                showAboutDialog(
                                  context: context,
                                  applicationName: 'Your App',
                                  applicationVersion: '1.0.0',
                                  children: const [
                                    Text('A short description about the app goes here.'),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Logout button card
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16),
                          child: Column(
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.logout, color: Colors.red),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Log out',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  icon: _isLoadingSignOut
                                      ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                      : const Icon(Icons.logout),
                                  label: Text(_isLoadingSignOut ? 'Signing out...' : 'Sign out'),
                                  onPressed: _isLoadingSignOut
                                      ? null
                                      : () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Sign out'),
                                        content: const Text('Are you sure you want to sign out?'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true) {
                                      await _signOut();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),
                      // small footer
                      Text(
                        'Made with ❤️',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
