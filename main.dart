import 'package:flutter/material.dart';

void main() {
  runApp(const CampXApp());
}

/// ------------------------------------------------------------
/// Simple in-memory models & app state (no backend).
/// ------------------------------------------------------------

class User {
  final String id;
  String name;
  String email;
  String branch;
  int year;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.branch = 'CSE',
    this.year = 1,
  });
}

class Event {
  final String id;
  final String title;
  final DateTime date;
  final String description;
  bool rsvped;

  Event({
    required this.id,
    required this.title,
    required this.date,
    required this.description,
    this.rsvped = false,
  });
}

class Club {
  final String id;
  final String name;
  final String description;
  bool joined;

  Club({
    required this.id,
    required this.name,
    required this.description,
    this.joined = false,
  });
}

class FeeItem {
  final String id;
  final String label;
  final double amount;
  bool paid;

  FeeItem({
    required this.id,
    required this.label,
    required this.amount,
    this.paid = false,
  });
}

class AttendanceRecord {
  final DateTime date;
  final bool present;
  AttendanceRecord(this.date, this.present);
}

class AppState extends ChangeNotifier {
  User? currentUser;
  final Map<String, String> _users = {}; // email -> password (mock)

  final List<Event> events = [
    Event(
      id: 'e1',
      title: 'CampX Orientation',
      date: DateTime.now().add(const Duration(days: 2)),
      description: 'Kick-off session with mentors & peers',
    ),
    Event(
      id: 'e2',
      title: 'Flutter Workshop',
      date: DateTime.now().add(const Duration(days: 5)),
      description: 'Build your first cross-platform app',
    ),
  ];

  final List<Club> clubs = [
    Club(id: 'c1', name: 'Coding Club', description: 'Weekly coding challenges'),
    Club(id: 'c2', name: 'Robotics', description: 'Bots, sensors & fun'),
    Club(id: 'c3', name: 'Arts & Design', description: 'UI/UX, posters, more'),
  ];

  final List<FeeItem> fees = [
    FeeItem(id: 'f1', label: 'Tuition - Sem 1', amount: 25000),
    FeeItem(id: 'f2', label: 'Library', amount: 1000),
    FeeItem(id: 'f3', label: 'CampX Club Pass', amount: 500),
  ];

  final List<AttendanceRecord> attendance = [];

  bool get isLoggedIn => currentUser != null;

  String? register({required String name, required String email, required String password}) {
    if (_users.containsKey(email)) return 'Email already registered';
    _users[email] = password;
    currentUser = User(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, email: email);
    notifyListeners();
    return null; // success
  }

  String? login({required String email, required String password}) {
    if (!_users.containsKey(email)) return 'No account found for this email';
    if (_users[email] != password) return 'Invalid password';
    currentUser ??= User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: email.split('@').first,
      email: email,
    );
    notifyListeners();
    return null;
  }

  void logout() {
    currentUser = null;
    notifyListeners();
  }

  void toggleRSVP(String eventId) {
    final idx = events.indexWhere((e) => e.id == eventId);
    if (idx != -1) {
      events[idx].rsvped = !events[idx].rsvped;
      notifyListeners();
    }
  }

  void toggleClub(String clubId) {
    final idx = clubs.indexWhere((c) => c.id == clubId);
    if (idx != -1) {
      clubs[idx].joined = !clubs[idx].joined;
      notifyListeners();
    }
  }

  void markPresentToday() {
    final today = DateUtils.dateOnly(DateTime.now());
    final exists = attendance.any((a) => DateUtils.isSameDay(a.date, today));
    if (!exists) {
      attendance.add(AttendanceRecord(today, true));
      notifyListeners();
    }
  }

  void toggleFeePaid(String feeId) {
    final idx = fees.indexWhere((f) => f.id == feeId);
    if (idx != -1) {
      fees[idx].paid = !fees[idx].paid;
      notifyListeners();
    }
  }

  void updateProfile({String? name, String? branch, int? year}) {
    if (currentUser == null) return;
    if (name != null) currentUser!.name = name;
    if (branch != null) currentUser!.branch = branch;
    if (year != null) currentUser!.year = year;
    notifyListeners();
  }
}

/// ------------------------------------------------------------
/// Root App & State Provider (very light DIY)
/// ------------------------------------------------------------

class AppProvider extends InheritedNotifier<AppState> {
  const AppProvider({super.key, required AppState notifier, required Widget child})
      : super(notifier: notifier, child: child);

  static AppState of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<AppProvider>();
    assert(provider != null, 'AppProvider not found');
    return provider!.notifier!;
  }
}

class CampXApp extends StatefulWidget {
  const CampXApp({super.key});

  @override
  State<CampXApp> createState() => _CampXAppState();
}

class _CampXAppState extends State<CampXApp> {
  final AppState state = AppState();

  @override
  Widget build(BuildContext context) {
    return AppProvider(
      notifier: state,
      child: MaterialApp(
        title: 'Student CampX',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashDecider(),
          '/login': (context) => const LoginPage(),
          '/register': (context) => const RegisterPage(),
          '/home': (context) => const HomeShell(),
        },
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Splash / Router Decider
/// ------------------------------------------------------------

class SplashDecider extends StatelessWidget {
  const SplashDecider({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    Future.microtask(() {
      Navigator.of(context).pushReplacementNamed(app.isLoggedIn ? '/home' : '/login');
    });
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// ------------------------------------------------------------
/// Auth Pages
/// ------------------------------------------------------------

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.school, size: 72),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 4) ? 'Min 4 chars' : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final err = app.login(email: _email.text.trim(), password: _password.text);
                          if (err != null) {
                            setState(() => _error = err);
                          } else {
                            Navigator.pushReplacementNamed(context, '/home');
                          }
                        }
                      },
                      child: const Text('Login'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pushReplacementNamed(context, '/register'),
                    child: const Text('Create an account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.how_to_reg, size: 72),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => (v == null || v.isEmpty) ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 4) ? 'Min 4 chars' : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final err = app.register(
                            name: _name.text.trim(),
                            email: _email.text.trim(),
                            password: _password.text,
                          );
                          if (err != null) {
                            setState(() => _error = err);
                          } else {
                            Navigator.pushReplacementNamed(context, '/home');
                          }
                        }
                      },
                      child: const Text('Create account'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                    child: const Text('Already have an account? Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Home Shell with Bottom Navigation
/// ------------------------------------------------------------

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _pages = const [
    ProfilePage(),
    AttendancePage(),
    EventsPage(),
    ClubsPage(),
    FeesPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student CampX'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _index = 0),
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profile',
          ),
          IconButton(
            onPressed: () {
              app.logout();
              Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.check_circle), label: 'Attendance'),
          NavigationDestination(icon: Icon(Icons.event), label: 'Events'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Clubs'),
          NavigationDestination(icon: Icon(Icons.payments), label: 'Fees'),
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Profile Page
/// ------------------------------------------------------------

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _branch;
  late TextEditingController _year;

  @override
  void initState() {
    super.initState();
    final user = AppProvider.of(context).currentUser ??
        User(id: '0', name: 'Student', email: 'student@campx.app');
    _name = TextEditingController(text: user.name);
    _branch = TextEditingController(text: user.branch);
    _year = TextEditingController(text: user.year.toString());
  }

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    final user = app.currentUser!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 32, child: Text(user.name.isNotEmpty ? user.name[0] : '?')),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                        Text(user.email, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  )
                ],
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Edit Profile', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'Name'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _branch,
                          decoration: const InputDecoration(labelText: 'Branch'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _year,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Year'),
                          validator: (v) {
                            final n = int.tryParse(v ?? '');
                            if (n == null || n < 1 || n > 4) return 'Enter 1-4';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            FilledButton(
                              onPressed: () {
                                if (_formKey.currentState!.validate()) {
                                  app.updateProfile(
                                    name: _name.text.trim(),
                                    branch: _branch.text.trim(),
                                    year: int.parse(_year.text),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Profile updated')),
                                  );
                                }
                              },
                              child: const Text('Save'),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Attendance Page
/// ------------------------------------------------------------

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Attendance', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: app.markPresentToday,
                icon: const Icon(Icons.check),
                label: const Text('Mark Present Today'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: app.attendance.isEmpty
                ? const Center(child: Text('No attendance marked yet'))
                : ListView.builder(
                    itemCount: app.attendance.length,
                    itemBuilder: (_, i) {
                      final a = app.attendance[i];
                      return ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: Text('${a.date.day}/${a.date.month}/${a.date.year}'),
                        trailing: a.present
                            ? const Chip(label: Text('Present'))
                            : const Chip(label: Text('Absent')),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Events Page
/// ------------------------------------------------------------

class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Events', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: app.events.length,
              itemBuilder: (_, i) {
                final e = app.events[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.event),
                    title: Text(e.title),
                    subtitle: Text(
                      '${e.date.day}/${e.date.month}/${e.date.year} • ${e.description}',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => app.toggleRSVP(e.id),
                      child: Text(e.rsvped ? 'RSVPed' : 'RSVP'),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Clubs Page
/// ------------------------------------------------------------

class ClubsPage extends StatelessWidget {
  const ClubsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CampX Clubs', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: app.clubs.length,
              itemBuilder: (_, i) {
                final c = app.clubs[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.groups),
                    title: Text(c.name),
                    subtitle: Text(c.description),
                    trailing: FilledButton.tonal(
                      onPressed: () => app.toggleClub(c.id),
                      child: Text(c.joined ? 'Joined' : 'Join'),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// Fees Page
/// ------------------------------------------------------------

class FeesPage extends StatelessWidget {
  const FeesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppProvider.of(context);
    final total = app.fees.fold<double>(0.0, (p, f) => p + f.amount);
    final paid = app.fees.where((f) => f.paid).fold<double>(0.0, (p, f) => p + f.amount);
    final due = total - paid;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fees', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _SummaryTile(label: 'Total', value: '₹${total.toStringAsFixed(2)}', icon: Icons.receipt_long),
              _SummaryTile(label: 'Paid', value: '₹${paid.toStringAsFixed(2)}', icon: Icons.task_alt),
              _SummaryTile(label: 'Due', value: '₹${due.toStringAsFixed(2)}', icon: Icons.warning_amber),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: app.fees.length,
              itemBuilder: (_, i) {
                final f = app.fees[i];
                return Card(
                  child: ListTile(
                    leading: Icon(f.paid ? Icons.check_circle : Icons.radio_button_unchecked),
                    title: Text(f.label),
                    subtitle: Text('₹${f.amount.toStringAsFixed(2)}'),
                    trailing: FilledButton.tonal(
                      onPressed: () => app.toggleFeePaid(f.id),
                      child: Text(f.paid ? 'Mark Unpaid' : 'Mark Paid'),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _SummaryTile({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                Text(value, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
