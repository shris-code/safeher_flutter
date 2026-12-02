
import 'package:flutter/material.dart';
import 'screens/emergency_contacts_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:record/record.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/login_screen.dart';
import 'services/location_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SafeHerApp());
}

class SafeHerApp extends StatelessWidget {
  const SafeHerApp({super.key});




  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SafeHer',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFF7FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE83E78),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFFE83E78),
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          return const HomeScreen();
        }

        return const LoginScreen();
      },
    );
  }
}


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  final AudioRecorder audioRecorder = AudioRecorder();
  bool isRecording = false;
  String? recordingPath;

  Future<void> toggleRecording() async {
    try {
      if (!isRecording) {
        if (await audioRecorder.hasPermission()) {
          final directory = await getApplicationDocumentsDirectory();

          recordingPath =
          '${directory.path}/safeher_${DateTime.now().millisecondsSinceEpoch}.m4a';

          await audioRecorder.start(
            const RecordConfig(encoder: AudioEncoder.aacLc),
            path: recordingPath!,
          );

          setState(() => isRecording = true);
        }
      } else {
        recordingPath = await audioRecorder.stop();
        setState(() => isRecording = false);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Recording saved: $recordingPath'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recording error: $e')),
      );
    }
  }
  Widget buildLocationPage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.location_on,
              size: 85,
              color: Color(0xFFE83E78),
            ),
            const SizedBox(height: 20),
            const Text(
              'Live Location',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Get your current GPS location and share it with trusted people.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            ElevatedButton.icon(
              onPressed: () async {
                try {
                  final position =
                  await LocationService.getCurrentLocation();

                  final message =
                      'EMERGENCY SOS ALERT!\n'
                      'I need help. My current location is:\n'
                      'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';

                  if (!mounted) return;

                  showDialog(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Your Location'),
                      content: Text(
                        'Latitude: ${position.latitude}\n'
                            'Longitude: ${position.longitude}',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Close'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(dialogContext);
                            await SharePlus.instance.share(
                              ShareParams(text: message),
                            );
                          },
                          child: const Text('Share Location'),
                        ),
                      ],
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Location error: $e')),
                  );
                }
              },
              icon: const Icon(Icons.my_location),
              label: const Text('Get My Location'),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSettingsPage() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.settings,
              size: 80,
              color: Color(0xFFE83E78),
            ),
            const SizedBox(height: 20),
            const Text(
              'Settings',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.person, color: Colors.pink),
              title: const Text('My Profile'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: showProfileDialog,
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
              },
            ),
          ],
        ),
      ),
    );
  }



  void showSOSDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Emergency SOS'),
        content: const Text(
          'Are you in an emergency? Your current GPS location will be retrieved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Getting your current location...'),
                ),
              );

              try {
                final position =
                await LocationService.getCurrentLocation();

                if (!mounted) return;

                showDialog(
                  context: context,
                  builder: (resultContext) => AlertDialog(
                    title: const Text('Emergency Location Ready'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Location retrieved successfully!',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('Latitude: ${position.latitude}'),
                        const SizedBox(height: 8),
                        Text('Longitude: ${position.longitude}'),
                        const SizedBox(height: 12),
                        const Text(
                          'No alert has been sent yet.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(resultContext),
                        child: const Text('Close'),
                      ),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.share),
                        label: const Text('Share Location'),
                        onPressed: () async {
                          final message =
                              'EMERGENCY SOS ALERT!\n'
                              'I need help. My current location is:\n'
                              'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';

                          Navigator.pop(resultContext);

                          await SharePlus.instance.share(
                            ShareParams(text: message),
                          );
                        },
                      ),
                    ],
                  ),
                );
              } catch (e) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Location error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Confirm SOS'),
          ),
        ],
      ),
    );
  }

  void showProfileDialog() {
    final user = FirebaseAuth.instance.currentUser;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Color(0xFFE83E78),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFFFFE7EF),
              child: Icon(
                Icons.person,
                size: 45,
                color: Color(0xFFE83E78),
              ),
            ),
            const SizedBox(height: 15),
            Text(
              user?.displayName?.isNotEmpty == true
                  ? user!.displayName!
                  : 'SafeHer User',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(user?.email ?? 'No email available'),
            const SizedBox(height: 20),
            const Divider(),
            ListTile(
              leading: const Icon(
                Icons.verified_user,
                color: Colors.pink,
              ),
              title: const Text('Account Status'),
              subtitle: const Text('Logged in'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
            onPressed: () async {
              Navigator.pop(dialogContext);

              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }




  Widget featureCard(
      IconData icon,
      String title,
      String subtitle,
      Color color,
      ) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
        onTap: () async {
          if (title == 'Trusted Contacts') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const EmergencyContactsScreen(),
              ),
            );
          } else if (title == 'Live Location') {
            setState(() {
              selectedIndex = 1;
            });
          } else if (title == 'Audio Recording') {
            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Audio Recording'),
                content: Text(
                  isRecording
                      ? 'Recording is in progress.'
                      : 'Start an emergency audio recording?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Close'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      await toggleRecording();
                    },
                    child: Text(isRecording ? 'Stop Recording' : 'Start Recording'),
                  ),
                ],
              ),
            );
          }else if (title == 'Emergency Call') {
            final Uri phoneUri = Uri(scheme: 'tel', path: '112');

            if (await canLaunchUrl(phoneUri)) {
              await launchUrl(phoneUri);
            } else {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Unable to open phone dialer')),
              );
            }
          }

      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withOpacity(0.06),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF7FA),
        title: const Text(
          'SafeHer',
          style: TextStyle(
            color: Color(0xFFE83E78),
            fontWeight: FontWeight.bold,
            fontSize: 25,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            onPressed: showProfileDialog,
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),

      body: selectedIndex == 0
          ? SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hello, Stay Safe! 👋',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your safety is our priority.',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFE83E78),
                    Color(0xFFAA398F),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                children: [
                  const Text(
                    'ARE YOU IN AN EMERGENCY?',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  GestureDetector(
                    onTap: showSOSDialog,
                    child: Container(
                      height: 145,
                      width: 145,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: Colors.white70,
                          width: 8,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 15,
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.warning_rounded,
                            color: Color(0xFFE83E78),
                            size: 42,
                          ),
                          Text(
                            'SOS',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFE83E78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),
                  const Text(
                    'Tap SOS for emergency assistance',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Safety Features',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 13,
              mainAxisSpacing: 13,
              childAspectRatio: 1.2,
              children: [
                featureCard(
                  Icons.contacts,
                  'Trusted Contacts',
                  'Manage your contacts',
                  Colors.pink,
                ),
                featureCard(
                  Icons.location_on,
                  'Live Location',
                  'Share your location',
                  Colors.blue,
                ),
                featureCard(
                  Icons.call,
                  'Emergency Call',
                  'Call for help',
                  Colors.red,
                ),
                featureCard(
                  Icons.mic,
                  'Audio Recording',
                  'Emergency recording',
                  Colors.deepPurple,
                ),
              ],
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE7EF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: Color(0xFFE83E78),
                    size: 35,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Stay alert. Stay confident. Stay safe!',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      )
          : selectedIndex == 1
          ? buildLocationPage()
          : selectedIndex == 2
          ? const EmergencyContactsScreen()
          : buildSettingsPage(),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: const Color(0xFFE83E78),
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: 'Location',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.contacts),
            label: 'Contacts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
