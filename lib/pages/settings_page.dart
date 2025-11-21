import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  bool darkMode = false;
  bool notifications = true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));

    _fadeAnimation =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget settingTile({
    required IconData icon,
    required String title,
    required Color color,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 20),

            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87),
              ),
            ),

            trailing ?? const SizedBox(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // ------- HEADER -------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                  top: 60, left: 25, right: 25, bottom: 30),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF4C6EF5), Color(0xFF6E5AF5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Settings",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Customize your experience",
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ------- SETTINGS BODY -------
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: ListView(
                  children: [
                    // Dark Mode Toggle
                    settingTile(
                      icon: Icons.dark_mode_rounded,
                      title: "Dark Mode",
                      color: Colors.indigo,
                      trailing: Switch(
                        value: darkMode,
                        activeThumbColor: Colors.indigo,
                        onChanged: (value) {
                          setState(() => darkMode = value);
                        },
                      ),
                    ),

                    // Notifications
                    settingTile(
                      icon: Icons.notifications_active_rounded,
                      title: "Notifications",
                      color: Colors.deepOrange,
                      trailing: Switch(
                        value: notifications,
                        activeThumbColor: Colors.deepOrange,
                        onChanged: (value) {
                          setState(() => notifications = value);
                        },
                      ),
                    ),

                    // Change Password
                    settingTile(
                      icon: Icons.lock_rounded,
                      title: "Change Password",
                      color: Colors.green,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text("Password change coming soon!")),
                        );
                      },
                    ),

                    // About App
                    settingTile(
                      icon: Icons.info_rounded,
                      title: "About Attendify",
                      color: Colors.blueAccent,
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: "Attendify",
                          applicationVersion: "1.0.0",
                          children: [
                            Text(
                              "A modern and smart attendance tracking system built using Flutter.",
                              style: GoogleFonts.poppins(),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 30),

                    // Logout
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacementNamed(
                            context, "/student-login");
                      },
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Center(
                          child: Text(
                            "LOG OUT",
                            style: GoogleFonts.poppins(
                              color: Colors.redAccent,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
