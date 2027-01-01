
import 'package:cloud_firestore/cloud_firestore.dart';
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
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snap) =>
            snap.data == null
                ? const LoginPage()
                : (snap.data!.displayName ?? '').isEmpty
                    ? const NamePage()
                    : const HomePage(),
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

Future<void> saveProfile() {
  final u = FirebaseAuth.instance.currentUser!;
  return FirebaseFirestore.instanceFor(
      app: Firebase.app(), databaseId: 'default')
      .collection('users')
      .doc(u.uid)
      .set({'name': u.displayName});
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.otherId, this.otherName});
  final String? otherId;
  final String? otherName;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final text = TextEditingController();
  late final CollectionReference<Map<String, dynamic>> messages;
  late final stream =
      messages.orderBy('createdAt', descending: true).limit(50).snapshots();
  final user = FirebaseAuth.instance.currentUser!;

  @override
  void initState() {
    super.initState();
    final db = FirebaseFirestore.instanceFor(
      app: Firebase.app(), databaseId: 'default');
    if (widget.otherId == null) {
      messages = db.collection('messages');
      saveProfile().catchError((e) => debugPrint('$e'));
    } else {
      final ids = [user.uid, widget.otherId!]..sort();
      messages = db.collection('chats').doc(ids.join('_')).collection('messages');
    }
  }

  Future<void> send() async {
    final value = text.text.trim();
    if (value.isEmpty) return;
    text.clear();
    try {
      await messages.add({
        'uid': user.uid,
        'name': FirebaseAuth.instance.currentUser!.displayName,
        'text': value,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('ما اترسلت: ${e.code}')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.otherName ?? 'Tebeldi Chat 🌳'),
        actions: widget.otherId != null ? null : [
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'محادثة خاصة',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const PeoplePage())),
          ),
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'اسمي',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const NamePage())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'خروج',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder(
                stream: stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(child: Text('تعذّر تحميل الرسائل'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snap.data!.docs;
                  return ListView.builder(
                    reverse: true,
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final m = docs[i].data();
                      final mine = m['uid'] == user.uid;
                      final at = (m['createdAt'] as Timestamp?)?.toDate();
                      final time = at == null
                          ? '...'
                          : TimeOfDay.fromDateTime(at).format(context);
                      return Align(
                        alignment: mine
                            ? AlignmentDirectional.centerStart
                            : AlignmentDirectional.centerEnd,
                        child: Card(
                          color: mine ? const Color(0xFFD7F0C8) : null,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              mine
                                  ? '${m['text']}\n$time'
                                  : '${m['name']}\n${m['text']}\n$time',
                              style: const TextStyle(
                                  fontSize: 17, color: Colors.black87),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: text,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                          hintText: 'اكتب رسالتك', counterText: ''),
                    ),
                  ),
                  IconButton.filled(
                      onPressed: send, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NamePage extends StatefulWidget {
  const NamePage({super.key});

  @override
  State<NamePage> createState() => _NamePageState();
}

class _NamePageState extends State<NamePage> {
  final name = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.displayName ?? '');
  String error = '';

  Future<void> save() async {
    final value = name.text.trim();
    if (value.length < 2) {
      setState(() => error = 'اكتب حرفين على الأقل');
      return;
    }
    final navigator = Navigator.of(context);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      await user.updateDisplayName(value);
      await user.getIdToken(true);
      await saveProfile();
      if (mounted && navigator.canPop()) navigator.pop();
    } on FirebaseException catch (e) {
      if (mounted) setState(() => error = 'حصل خطأ: ${e.code}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اسمك في تبلدي')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: name,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'الاسم'),
          ),
          Text(error, style: const TextStyle(color: Colors.red)),
          FilledButton(onPressed: save, child: const Text('حفظ')),
        ],
      ),
    );
  }
}

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('اختار زول')),
      body: StreamBuilder(
        stream: FirebaseFirestore.instanceFor(
      app: Firebase.app(), databaseId: 'default')
            .collection('users')
            .orderBy('name')
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('تعذّر تحميل القائمة'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final people = snap.data!.docs.where((d) => d.id != me).toList();
          if (people.isEmpty) {
            return const Center(child: Text('لسه ما في زول غيرك'));
          }
          return ListView(
            children: [
              for (final p in people)
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text('${p.data()['name']}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HomePage(
                          otherId: p.id, otherName: '${p.data()['name']}'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
