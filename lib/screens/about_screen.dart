import 'package:flutter/material.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;
  late Animation<double> _rotateAnimation;

  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _glowAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: 0.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.reverse();
      }
    });
  }

  void _triggerEasterEgg() {
    if (!_isAnimating) {
      _isAnimating = true;
      _controller.forward().then((_) => _isAnimating = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.grey[100] : Colors.grey[900];
    final subTextColor = isDark ? Colors.grey[500] : Colors.grey[600];
    final accentColor =
        isDark ? const Color.fromARGB(255, 237, 253, 255) : Colors.blueGrey.shade700;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      colors: [Color.fromARGB(255, 85, 29, 130), Colors.indigo],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : const LinearGradient(
                      colors: [Color(0xFFF5F7FA), Color(0xFFD7E1EC)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 40), // shifted up
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _triggerEasterEgg,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (_, child) {
                      return Transform.rotate(
                        angle: _rotateAnimation.value,
                        child: Transform.scale(
                          scale: _glowAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 58,
                      backgroundColor: accentColor.withOpacity(0.15),
                      child: const CircleAvatar(
                        radius: 50,
                        backgroundImage: AssetImage('assets/dev_avatar.png'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Kapil SF',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                Text(
                  'Brain Scientist 🧠 | App Dev 💻 | Product Manager ✨',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 14.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.white.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'About This App 🪄',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  'Crafted by Curiosity, Coded with Cortex. part neurons, part neural nets. \n\n Designed for thinkers, dreamers, late-night tinkerers, and every genius who jots down a life-changing idea at 2AM.\n\n',
                              style: TextStyle(color: textColor),
                            ),
                            TextSpan(
                              text: 'Developed by Kapil SF, ',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textColor),
                            ),
                            TextSpan(
                              text:
                                  'a Cognitive Scientist, Psychologist at heart,  part coder, UX purist and  a compulsive manager of chaos.\n\n',
                              style: TextStyle(color: textColor),
                            ),
                            TextSpan(
                              text:
                                  'Every pixel, every transition, every feature... built to serve your thoughts without getting in their way.\n\n',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: textColor,
                              ),
                            ),
                            TextSpan(
                              text:
                                  'Whether you\'re writing your next big idea or your grocery list — this app respects your words.',
                              style: TextStyle(color: textColor),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '"Products fade. Experiences last."',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: subTextColor,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Version 1.0.0',
                  style: TextStyle(color: subTextColor, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
