
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyBGpN8KEbbBTOb_ziKoW_lhOrjDV-goLp8',
      appId: '1:21357548831:android:ecf0c092e0ad99338d8c2a',
      messagingSenderId: '21357548831',
      projectId: 'tebeldi',
    ),
  );
  runApp(const TebeldiApp());
}

class TebeldiApp extends StatelessWidget {
  const TebeldiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tebeldi Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1F4D3A)),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) =>
            snap.data == null ? const LoginPage() : const HomePage(),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool isNew = false;
  bool busy = false;
  String error = '';

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final auth = FirebaseAuth.instance;
      if (isNew) {
        await auth.createUserWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      error = switch (e.code) {
        'invalid-email' => 'الإيميل غير صحيح',
        'weak-password' => 'كلمة السر ضعيفة، اكتب 6 خانات على الأقل',
        'email-already-in-use' => 'الإيميل دا مسجل من قبل',
        'invalid-credential' => 'الإيميل أو كلمة السر غلط',
        'network-request-failed' => 'في مشكلة في الإنترنت',
        _ => 'حصل خطأ: ${e.code}',
      };
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tebeldi Chat 🌳')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'الإيميل'),
          ),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة السر'),
          ),
          const SizedBox(height: 16),
          Text(error, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(isNew ? 'إنشاء حساب' : 'دخول'),
          ),
          TextButton(
            onPressed: () => setState(() => isNew = !isNew),
            child: Text(isNew ? 'عندي حساب' : 'حساب جديد'),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tebeldi Chat 🌳'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'خروج',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Center(child: Text('مرحب بيك\n${user?.email ?? ''}',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 22))),
    );
  }
}
