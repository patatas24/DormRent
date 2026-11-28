import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://xbpijuuppzkgcaojzzqk.supabase.co';
const String supabaseAnonKey = 'sb_publishable_kC_KqCGd9Y_72iVS1a_9RQ_YDeSoPDa';

const LatLng _polanguiCenter = LatLng(13.2923, 123.4856);
final Map<String, LatLng> _knownPolanguiLocations = {
  'bicol university polangui': _polanguiCenter,
  'centro occidental': _polanguiCenter,
  'ubaliw': const LatLng(13.2965, 123.4810),
  'basud': const LatLng(13.2890, 123.4910),
  'magurang': const LatLng(13.2855, 123.4795),
  'ponso': const LatLng(13.3040, 123.4950),
  'sugcad': const LatLng(13.2980, 123.4920),
  'gabon': const LatLng(13.2885, 123.4840),
  'polangui public market': const LatLng(13.2932, 123.4868),
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const DormRentApp());
}

class DormRentApp extends StatelessWidget {
  const DormRentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DormRent',
      debugShowCheckedModeBanner: false,
      theme: _dormRentTheme,
      home: const SessionRouter(),
    );
  }
}

const Color _lavenderWhite = Color(0xFFF8F5FF);
const Color _softViolet = Color(0xFFEDE7F6);
const Color _subtleBorder = Color(0xFFD1C4E9);

final ThemeData _dormRentTheme = ThemeData(
  useMaterial3: true,
  colorScheme: const ColorScheme.light(
    primary: Color(0xFF7E57C2),
    onPrimary: Colors.white,
    secondary: Color(0xFF9575CD),
    onSecondary: Colors.white,
    primaryContainer: _softViolet,
    onPrimaryContainer: Color(0xFF311B55),
    secondaryContainer: _softViolet,
    onSecondaryContainer: Color(0xFF45277A),
    surface: Colors.white,
    onSurface: Color(0xFF241E2B),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: Colors.white,
    outline: _subtleBorder,
    outlineVariant: _subtleBorder,
  ),
  scaffoldBackgroundColor: _lavenderWhite,
  appBarTheme: const AppBarTheme(
    backgroundColor: _lavenderWhite,
    surfaceTintColor: Colors.transparent,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: _subtleBorder),
    ),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: _softViolet,
    surfaceTintColor: Colors.transparent,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: _softViolet,
    selectedColor: _softViolet,
    side: const BorderSide(color: _subtleBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _subtleBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _subtleBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFF7E57C2), width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

class SessionRouter extends StatefulWidget {
  const SessionRouter({super.key});

  @override
  State<SessionRouter> createState() => _SessionRouterState();
}

class _SessionRouterState extends State<SessionRouter> {
  Widget? _destination;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _resolveSession();
  }

  Future<void> _resolveSession() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        _destination = const LoginScreen();
      } else {
        final administrator = await client
            .from('administrators')
            .select('id')
            .eq('id', user.id)
            .maybeSingle();
        if (administrator != null) {
          _destination = const AdminHomeScreen();
        } else {
          final owner = await client
              .from('property_owners')
              .select('is_active')
              .eq('id', user.id)
              .maybeSingle();
          if (owner != null) {
            if (owner['is_active'] != true) {
              await client.auth.signOut();
              throw const FormatException(
                'Your property owner account is inactive. Please contact support.',
              );
            }
            _destination = const OwnerHomeScreen();
          } else {
            final student = await client
                .from('students')
                .select('is_active')
                .eq('id', user.id)
                .maybeSingle();
            if (student == null) {
              await client.auth.signOut();
              throw const FormatException(
                'No DormRent profile is associated with this account.',
              );
            }
            if (student['is_active'] != true) {
              await client.auth.signOut();
              throw const FormatException(
                'Your student account is inactive. Please contact support.',
              );
            }
            _destination = const StudentHomeScreen();
          }
        }
      }
    } on Exception catch (error) {
      _error = error is FormatException ? error.message : error.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _resolveSession,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (mounted) {
                      setState(() {
                        _error = null;
                        _destination = const LoginScreen();
                      });
                    }
                  },
                  child: const Text('Go to login'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return _destination ?? const LoginScreen();
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final user = response.user;
      if (user == null) {
        throw const FormatException('Sign-in did not return a user account.');
      }

      final client = Supabase.instance.client;
      final administrator = await client
          .from('administrators')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (administrator != null) {
        _openHome(const AdminHomeScreen());
        return;
      }

      final owner = await client
          .from('property_owners')
          .select('is_active')
          .eq('id', user.id)
          .maybeSingle();
      if (owner != null) {
        if (owner['is_active'] != true) {
          await client.auth.signOut();
          throw const FormatException(
            'Your property owner account is inactive. Please contact support.',
          );
        }
        _openHome(const OwnerHomeScreen());
        return;
      }

      final student = await client
          .from('students')
          .select('is_active')
          .eq('id', user.id)
          .maybeSingle();
      if (student != null) {
        if (student['is_active'] != true) {
          await client.auth.signOut();
          throw const FormatException(
            'Your student account is inactive. Please contact support.',
          );
        }
        _openHome(const StudentHomeScreen());
        return;
      }

      await client.auth.signOut();
      throw const FormatException(
        'No DormRent profile is associated with this account.',
      );
    } on AuthException catch (error) {
      _showError(error.message);
    } on PostgrestException catch (error) {
      _showError(error.message);
    } on FormatException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openHome(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => screen),
      (_) => false,
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.home_work_rounded,
                      size: 52,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'DormRent',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Find your place near Bicol University Polangui.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 36),
                    Text(
                      'Welcome back',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !email.contains('@')) {
                          return 'Enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Enter your password.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isLoading ? null : _signIn,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Log in'),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                      child: const Text('New to DormRent? Create an account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum AccountRole { student, propertyOwner }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _contactNumberController = TextEditingController();

  AccountRole _role = AccountRole.student;
  bool _isLoading = false;
  bool _isComplete = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _contactNumberController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final client = Supabase.instance.client;
      final response = await client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _fullNameController.text.trim(),
          'role': _role == AccountRole.student ? 'student' : 'property_owner',
        },
      );
      final user = response.user;
      if (user == null) {
        throw const FormatException(
          'Account creation did not return a user. Please try again.',
        );
      }

      final fullName = _fullNameController.text.trim();
      final email = _emailController.text.trim();
      final contactNumber = _contactNumberController.text.trim();
      if (_role == AccountRole.student) {
        await client.from('students').insert({
          'id': user.id,
          'full_name': fullName,
          'email': email,
          'contact_number': contactNumber,
        });
      } else {
        await client.from('property_owners').insert({
          'id': user.id,
          'full_name': fullName,
          'email': email,
          'contact_number': contactNumber,
        });
      }

      if (mounted) setState(() => _isComplete = true);
    } on AuthException catch (error) {
      _showError(error.message);
    } on PostgrestException catch (error) {
      _showError(
        'Your login account was created, but the profile could not be saved: '
        '${error.message}',
      );
    } on FormatException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isComplete) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account created')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your DormRent account is ready.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'If email confirmation is enabled, verify your address before logging in.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _openLogin,
                    child: const Text('Continue to login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Join DormRent',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create an account to find or list a place to stay.',
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<AccountRole>(
                      key: const ValueKey('account-role'),
                      initialValue: _role,
                      decoration: const InputDecoration(
                        labelText: 'I am a',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: AccountRole.student,
                          child: Text('Student'),
                        ),
                        DropdownMenuItem(
                          value: AccountRole.propertyOwner,
                          child: Text('Property Owner'),
                        ),
                      ],
                      onChanged: _isLoading
                          ? null
                          : (role) {
                              if (role != null) setState(() => _role = role);
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _fullNameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter your full name.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !email.contains('@')) {
                          return 'Enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _contactNumberController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        labelText: 'Contact number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter your contact number.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create account'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _isLoading ? null : _openLogin,
                      child: const Text('Already have an account? Log in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum StudentPropertyCategory {
  boardingHouse,
  apartment;

  String get tableName => switch (this) {
    StudentPropertyCategory.boardingHouse => 'boarding_houses',
    StudentPropertyCategory.apartment => 'apartments',
  };

  String get label => switch (this) {
    StudentPropertyCategory.boardingHouse => 'Boarding House',
    StudentPropertyCategory.apartment => 'Apartment',
  };

  String get inventoryColumn => switch (this) {
    StudentPropertyCategory.boardingHouse => 'available_rooms',
    StudentPropertyCategory.apartment => 'available_units',
  };

  String get bookmarkColumn => switch (this) {
    StudentPropertyCategory.boardingHouse => 'boarding_house_id',
    StudentPropertyCategory.apartment => 'apartment_id',
  };
}

class StudentProperty {
  const StudentProperty({required this.category, required this.data});

  factory StudentProperty.fromMap(
    StudentPropertyCategory category,
    Map<String, dynamic> data,
  ) {
    return StudentProperty(category: category, data: Map.of(data));
  }

  final StudentPropertyCategory category;
  final Map<String, dynamic> data;

  String get id => data['id']?.toString() ?? '';
  String get key => '${category.tableName}:$id';
  String get name => data['name']?.toString() ?? 'Untitled property';
  String get description => data['description']?.toString() ?? '';
  String get address => data['address']?.toString() ?? '';
  String get ownerId => data['owner_id']?.toString() ?? '';
  String get roomType => data['room_type']?.toString() ?? '';
  double get monthlyPrice =>
      (data['monthly_price'] as num?)?.toDouble() ??
      double.tryParse(data['monthly_price']?.toString() ?? '') ??
      0;
  int get availableUnits =>
      (data[category.inventoryColumn] as num?)?.toInt() ??
      int.tryParse(data[category.inventoryColumn]?.toString() ?? '') ??
      0;
  double? get latitude => _coordinate('latitude');
  double? get longitude => _coordinate('longitude');
  bool get isVerified => data['is_verified'] == true;
  List<String> get imageUrls =>
      (data['image_urls'] as List? ?? const []).whereType<String>().toList();
  List<String> get amenities =>
      (data['amenities'] as List? ?? const []).whereType<String>().toList();

  double? _coordinate(String field) {
    final value = data[field];
    final coordinate = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    return coordinate != null && coordinate.isFinite ? coordinate : null;
  }
}

class PropertyDetailScreen extends StatefulWidget {
  const PropertyDetailScreen({
    required this.property,
    required this.isBookmarked,
    super.key,
  });

  final StudentProperty property;
  final bool isBookmarked;

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  static const _universityLatitude = 13.2923;
  static const _universityLongitude = 123.4856;

  late bool _isBookmarked;
  bool _isTogglingBookmark = false;
  bool _isLoadingOwner = true;
  bool _isSendingInquiry = false;
  String? _ownerError;
  Map<String, dynamic>? _owner;
  int _currentPhotoIndex = 0;
  final _pageController = PageController();

  SupabaseClient get _client => Supabase.instance.client;
  String? get _studentId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.isBookmarked;
    _loadOwner();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _hasValidCoordinates {
    final latitude = widget.property.latitude;
    final longitude = widget.property.longitude;
    return latitude != null &&
        longitude != null &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  double get _distanceMeters {
    if (!_hasValidCoordinates) return double.nan;
    return Geolocator.distanceBetween(
      _universityLatitude,
      _universityLongitude,
      widget.property.latitude!,
      widget.property.longitude!,
    );
  }

  String get _distanceLabel {
    final meters = _distanceMeters;
    if (!meters.isFinite) return 'Distance unavailable';
    return meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km from BU Polangui'
        : '${meters.round()} m from BU Polangui';
  }

  Future<void> _loadOwner() async {
    try {
      if (widget.property.ownerId.isEmpty) {
        throw const FormatException('The owner information is unavailable.');
      }
      final owner = await _client
          .from('property_owners')
          .select('full_name,contact_number')
          .eq('id', widget.property.ownerId)
          .maybeSingle();
      if (owner == null) {
        throw const FormatException('The property owner could not be found.');
      }
      if (mounted) {
        setState(() {
          _owner = owner;
          _isLoadingOwner = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _ownerError = error.toString();
          _isLoadingOwner = false;
        });
      }
    }
  }

  Future<void> _toggleBookmark() async {
    final studentId = _studentId;
    if (studentId == null) {
      _showMessage('Please sign in again to save properties.');
      return;
    }
    final shouldSave = !_isBookmarked;
    setState(() {
      _isBookmarked = shouldSave;
      _isTogglingBookmark = true;
    });
    try {
      final existing = await _client
          .from('bookmarks')
          .select('id')
          .eq('student_id', studentId)
          .eq(widget.property.category.bookmarkColumn, widget.property.id)
          .maybeSingle();
      if (shouldSave && existing == null) {
        await _client.from('bookmarks').insert({
          'student_id': studentId,
          'boarding_house_id':
              widget.property.category == StudentPropertyCategory.boardingHouse
              ? widget.property.id
              : null,
          'apartment_id':
              widget.property.category == StudentPropertyCategory.apartment
              ? widget.property.id
              : null,
        });
      } else if (!shouldSave && existing != null) {
        await _client
            .from('bookmarks')
            .delete()
            .eq('id', existing['id'].toString())
            .eq('student_id', studentId);
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _isBookmarked = !shouldSave);
        _showMessage('Could not update bookmark: $error');
      }
    } finally {
      if (mounted) setState(() => _isTogglingBookmark = false);
    }
  }

  Future<void> _composeInquiry() async {
    final controller = TextEditingController();
    String? message;
    try {
      message = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Send an inquiry',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Message to the owner',
                    hintText: 'Ask about availability or arrange a visit',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, controller.text.trim()),
                      child: const Text('Send'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
    if (message == null) return;
    if (message.trim().isEmpty) {
      _showMessage('Write a message before sending your inquiry.');
      return;
    }
    final studentId = _studentId;
    if (studentId == null) {
      _showMessage('Please sign in again before sending an inquiry.');
      return;
    }
    if (widget.property.ownerId.isEmpty) {
      _showMessage('The property owner is unavailable for inquiries.');
      return;
    }

    setState(() => _isSendingInquiry = true);
    try {
      await _client.from('inquiries').insert({
        'student_id': studentId,
        'owner_id': widget.property.ownerId,
        'boarding_house_id':
            widget.property.category == StudentPropertyCategory.boardingHouse
            ? widget.property.id
            : null,
        'apartment_id':
            widget.property.category == StudentPropertyCategory.apartment
            ? widget.property.id
            : null,
        'message': message.trim(),
        'status': 'Pending',
      });
      if (mounted) _showMessage('Your inquiry has been sent to the owner.');
    } on Exception catch (error) {
      _showMessage('Could not send inquiry: $error');
    } finally {
      if (mounted) setState(() => _isSendingInquiry = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;
    final photos = property.imageUrls;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Property details'),
        actions: [
          IconButton(
            tooltip: _isBookmarked ? 'Remove bookmark' : 'Save property',
            onPressed: _isTogglingBookmark ? null : _toggleBookmark,
            icon: _isTogglingBookmark
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildGallery(photos),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _DetailCategoryBadge(label: property.category.label),
                    _DetailStatusBadge(
                      label: property.isVerified
                          ? 'Verified'
                          : 'Pending Verification',
                      positive: property.isVerified,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  property.name,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  '₱${property.monthlyPrice.toStringAsFixed(2)} / month',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.bed_outlined),
                        title: const Text('Room type'),
                        subtitle: Text(property.roomType),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.meeting_room_outlined),
                        title: Text(
                          property.category ==
                                  StudentPropertyCategory.boardingHouse
                              ? 'Available rooms'
                              : 'Available units',
                        ),
                        subtitle: Text(property.availableUnits.toString()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'About this property',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  property.description.isEmpty
                      ? 'No description provided.'
                      : property.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (property.amenities.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Amenities',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: property.amenities
                        .map((amenity) => Chip(label: Text(amenity)))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 24),
                Text('Location', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                _buildLocationSection(),
                const SizedBox(height: 24),
                Text(
                  'Property owner',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                _buildOwnerCard(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: _isSendingInquiry ? null : _composeInquiry,
          icon: _isSendingInquiry
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send_outlined),
          label: Text(_isSendingInquiry ? 'Sending...' : 'Send Inquiry'),
        ),
      ),
    );
  }

  Widget _buildGallery(List<String> photos) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        SizedBox(
          height: 250,
          width: double.infinity,
          child: photos.isEmpty
              ? _DetailPhotoFallback(color: colors.surfaceContainerHigh)
              : PageView.builder(
                  controller: _pageController,
                  itemCount: photos.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPhotoIndex = index),
                  itemBuilder: (context, index) => Image.network(
                    photos[index],
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return _DetailPhotoFallback(
                        color: colors.surfaceContainerHigh,
                        loading: true,
                      );
                    },
                    errorBuilder: (_, _, _) => _DetailPhotoFallback(
                      color: colors.surfaceContainerHigh,
                    ),
                  ),
                ),
        ),
        if (photos.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  '${_currentPhotoIndex + 1} / ${photos.length}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLocationSection() {
    final property = widget.property;
    final latitude = property.latitude;
    final longitude = property.longitude;
    final colors = Theme.of(context).colorScheme;
    final locationDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.location_on_outlined, color: colors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                property.address.isEmpty
                    ? 'Address not provided'
                    : property.address,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          latitude == null || longitude == null
              ? 'Coordinates unavailable'
              : 'Coordinates: ${latitude.toStringAsFixed(6)}, '
                    '${longitude.toStringAsFixed(6)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(_distanceLabel, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );

    if (_hasValidCoordinates) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(latitude!, longitude!),
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.dormrent.app',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(latitude, longitude),
                        width: 48,
                        height: 48,
                        alignment: Alignment.bottomCenter,
                        child: const Icon(
                          Icons.location_on,
                          color: Color(0xFF7E57C2),
                          size: 42,
                        ),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('© OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: locationDetails,
            ),
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 132,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.location_on_outlined,
                size: 52,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            locationDetails,
          ],
        ),
      ),
    );
  }

  Widget _buildOwnerCard() {
    if (_isLoadingOwner) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_ownerError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.error_outline),
              const SizedBox(width: 10),
              Expanded(child: Text(_ownerError!)),
              IconButton(
                tooltip: 'Retry',
                onPressed: _loadOwner,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
      );
    }
    final owner = _owner;
    if (owner == null) return const SizedBox.shrink();
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(owner['full_name']?.toString() ?? 'Property owner'),
            subtitle: const Text('Property owner'),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: const Text('Contact number'),
            subtitle: Text(
              owner['contact_number']?.toString() ?? 'Not provided',
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailPhotoFallback extends StatelessWidget {
  const _DetailPhotoFallback({required this.color, this.loading = false});

  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Icon(
                Icons.home_work_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
      ),
    );
  }
}

class _DetailCategoryBadge extends StatelessWidget {
  const _DetailCategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DetailStatusBadge extends StatelessWidget {
  const _DetailStatusBadge({required this.label, required this.positive});

  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: positive ? colors.tertiaryContainer : colors.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: positive
                ? colors.onTertiaryContainer
                : colors.onErrorContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen>
    with WidgetsBindingObserver {
  final _searchController = TextEditingController();
  final MapController _mapController = MapController();
  int _selectedIndex = 0;
  StudentPropertyCategory? _categoryFilter;
  bool _verifiedOnly = false;
  bool _isMapExpanded = false;
  bool _isSearchingLocation = false;
  bool _isLocationLoading = false;
  bool _mapReady = false;
  double? _maxPrice;
  int? _nearbyRadiusMeters;
  LatLng? _searchedLocation;
  String? _searchedLocationLabel;
  String? _locationPrompt;
  LocationPermission? _locationPermission;
  Position? _currentPosition;
  StudentProperty? _selectedMapProperty;
  StreamSubscription<Position>? _positionSubscription;
  bool _isLoadingExplore = true;
  bool _isLoadingSaved = false;
  bool _isLoadingInquiries = false;
  bool _isLoadingProfile = false;
  String? _exploreError;
  String? _savedError;
  String? _inquiryError;
  String? _profileError;
  List<StudentProperty> _properties = [];
  List<StudentProperty> _savedProperties = [];
  List<Map<String, dynamic>> _inquiries = [];
  Map<String, String> _inquiryPropertyNames = {};
  Map<String, dynamic>? _profile;
  final Set<String> _bookmarkKeys = {};
  final Set<String> _updatingBookmarks = {};

  SupabaseClient get _client => Supabase.instance.client;
  String? get _studentId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadExplore();
    _startLocationTracking();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    unawaited(_positionSubscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _selectedIndex == 0 &&
        _positionSubscription == null) {
      _startLocationTracking();
    }
  }

  Future<void> _startLocationTracking({
    bool requestBrowserPermission = false,
  }) async {
    if (_isLocationLoading || _positionSubscription != null) return;
    if (mounted) {
      setState(() {
        _isLocationLoading = true;
        _locationPrompt = null;
      });
    }
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled && !(kIsWeb && requestBrowserPermission)) {
        if (mounted) {
          setState(() => _locationPrompt = 'Location services are turned off.');
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      _locationPermission = permission;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(
            () =>
                _locationPrompt = permission == LocationPermission.deniedForever
                ? 'Location permission is disabled for DormRent.'
                : 'Allow location access to see your position on the map.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _locationPrompt = null;
      });
      if (_mapReady && _searchedLocation == null) {
        _mapController.move(LatLng(position.latitude, position.longitude), 15);
      }

      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 10,
            ),
          ).listen(
            (nextPosition) {
              if (!mounted) return;
              setState(() => _currentPosition = nextPosition);
            },
            onError: (Object error) {
              _positionSubscription = null;
              if (!mounted) return;
              setState(
                () => _locationPrompt = 'Live location is unavailable: $error',
              );
            },
            cancelOnError: true,
          );
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _locationPrompt =
              'Could not get your location in time. Try again.',
        );
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _locationPrompt = 'Could not access location: $error');
      }
    } finally {
      if (mounted) setState(() => _isLocationLoading = false);
    }
  }

  Future<void> _enableLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (kIsWeb) {
          await _startLocationTracking(requestBrowserPermission: true);
        } else {
          await Geolocator.openLocationSettings();
        }
        return;
      }
      if (_locationPermission == LocationPermission.deniedForever) {
        if (kIsWeb) {
          _showMessage('Allow location for DormRent in your browser settings.');
          await _startLocationTracking();
        } else {
          await Geolocator.openAppSettings();
        }
        return;
      }
      await _startLocationTracking();
    } on Exception catch (error) {
      _showMessage('Could not open location settings: $error');
    }
  }

  Future<void> _centerOnMyLocation() async {
    final position = _currentPosition;
    if (position == null) {
      await _startLocationTracking();
      return;
    }
    if (_mapReady) {
      _mapController.move(LatLng(position.latitude, position.longitude), 16);
    }
  }

  Future<LatLng?> _resolveSearchLocation(String query) async {
    final normalized = query.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    final knownLocation = _knownPolanguiLocations[normalized];
    if (knownLocation != null) return knownLocation;

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': '$query, Polangui, Albay, Philippines',
      'limit': '1',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw FormatException(
        'Location search failed with status ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'Location search returned an invalid response.',
      );
    }
    final results = decoded;
    if (results.isEmpty) return null;
    final firstResult = results.first;
    if (firstResult is! Map<String, dynamic>) {
      throw const FormatException(
        'Location search returned an invalid result.',
      );
    }
    final result = firstResult;
    final latitude = double.tryParse(result['lat']?.toString() ?? '');
    final longitude = double.tryParse(result['lon']?.toString() ?? '');
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw const FormatException('The search result had invalid coordinates.');
    }
    return LatLng(latitude, longitude);
  }

  Future<void> _submitLocationSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      _showMessage('Enter a barangay, street, or landmark to search.');
      return;
    }
    setState(() => _isSearchingLocation = true);
    try {
      final location = await _resolveSearchLocation(query);
      if (location == null) {
        _showMessage('No matching location found in Polangui.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _searchedLocation = location;
        _searchedLocationLabel = query;
        _nearbyRadiusMeters = null;
        _selectedMapProperty = null;
      });
      if (_mapReady) _mapController.move(location, 16);
    } on Exception catch (error) {
      _showMessage('Could not search that location: $error');
    } finally {
      if (mounted) setState(() => _isSearchingLocation = false);
    }
  }

  void _clearLocationSearch() {
    _searchController.clear();
    setState(() {
      _searchedLocation = null;
      _searchedLocationLabel = null;
      _nearbyRadiusMeters = null;
      _selectedMapProperty = null;
    });
    if (_mapReady) _mapController.move(_polanguiCenter, 14);
  }

  LatLng? _propertyPoint(StudentProperty property) {
    final latitude = property.latitude;
    final longitude = property.longitude;
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    return LatLng(latitude, longitude);
  }

  double? _distanceTo(StudentProperty property, LatLng? from) {
    final point = _propertyPoint(property);
    if (point == null || from == null) return null;
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      point.latitude,
      point.longitude,
    );
  }

  String _distanceLabel(double? meters) {
    if (meters == null || !meters.isFinite) return 'Distance unavailable';
    return meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km'
        : '${meters.round()} m';
  }

  Future<void> _loadExplore() async {
    if (mounted) {
      setState(() {
        _isLoadingExplore = true;
        _exploreError = null;
      });
    }
    try {
      final studentId = _studentId;
      if (studentId == null) {
        throw const FormatException(
          'Please sign in again to explore properties.',
        );
      }
      final responses = await Future.wait([
        _client.from('boarding_houses').select().eq('is_available', true),
        _client.from('apartments').select().eq('is_available', true),
        _client
            .from('bookmarks')
            .select('boarding_house_id,apartment_id')
            .eq('student_id', studentId),
      ]);
      final properties = <StudentProperty>[
        ...(responses[0] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(
              (row) => StudentProperty.fromMap(
                StudentPropertyCategory.boardingHouse,
                row,
              ),
            ),
        ...(responses[1] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(
              (row) => StudentProperty.fromMap(
                StudentPropertyCategory.apartment,
                row,
              ),
            ),
      ];
      final bookmarkKeys = <String>{};
      for (final bookmark
          in (responses[2] as List<dynamic>)
              .whereType<Map<String, dynamic>>()) {
        final boardingHouseId = bookmark['boarding_house_id']?.toString();
        final apartmentId = bookmark['apartment_id']?.toString();
        if (boardingHouseId != null) {
          bookmarkKeys.add(
            '${StudentPropertyCategory.boardingHouse.tableName}:$boardingHouseId',
          );
        }
        if (apartmentId != null) {
          bookmarkKeys.add(
            '${StudentPropertyCategory.apartment.tableName}:$apartmentId',
          );
        }
      }
      if (mounted) {
        setState(() {
          _properties = properties;
          _bookmarkKeys
            ..clear()
            ..addAll(bookmarkKeys);
          _isLoadingExplore = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _exploreError = error.toString();
          _isLoadingExplore = false;
        });
      }
    }
  }

  Future<void> _loadSaved() async {
    if (mounted) {
      setState(() {
        _isLoadingSaved = true;
        _savedError = null;
      });
    }
    try {
      final studentId = _studentId;
      if (studentId == null) {
        throw const FormatException(
          'Please sign in again to view saved properties.',
        );
      }
      final bookmarks = await _client
          .from('bookmarks')
          .select('boarding_house_id,apartment_id')
          .eq('student_id', studentId);
      final boardingHouseIds = <String>{};
      final apartmentIds = <String>{};
      for (final bookmark in bookmarks) {
        final boardingHouseId = bookmark['boarding_house_id']?.toString();
        final apartmentId = bookmark['apartment_id']?.toString();
        if (boardingHouseId != null) boardingHouseIds.add(boardingHouseId);
        if (apartmentId != null) apartmentIds.add(apartmentId);
      }

      final properties = <StudentProperty>[];
      if (boardingHouseIds.isNotEmpty) {
        final rows = await _client
            .from('boarding_houses')
            .select()
            .inFilter('id', boardingHouseIds.toList());
        properties.addAll(
          rows.map(
            (row) => StudentProperty.fromMap(
              StudentPropertyCategory.boardingHouse,
              row,
            ),
          ),
        );
      }
      if (apartmentIds.isNotEmpty) {
        final rows = await _client
            .from('apartments')
            .select()
            .inFilter('id', apartmentIds.toList());
        properties.addAll(
          rows.map(
            (row) =>
                StudentProperty.fromMap(StudentPropertyCategory.apartment, row),
          ),
        );
      }
      properties.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      if (mounted) {
        setState(() {
          _savedProperties = properties;
          _isLoadingSaved = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _savedError = error.toString();
          _isLoadingSaved = false;
        });
      }
    }
  }

  Future<void> _loadInquiries() async {
    if (mounted) {
      setState(() {
        _isLoadingInquiries = true;
        _inquiryError = null;
      });
    }
    try {
      final studentId = _studentId;
      if (studentId == null) {
        throw const FormatException(
          'Please sign in again to view your inquiries.',
        );
      }
      final rows = await _client
          .from('inquiries')
          .select()
          .eq('student_id', studentId)
          .order('created_at', ascending: false);
      final boardingHouseIds = <String>{};
      final apartmentIds = <String>{};
      for (final inquiry in rows) {
        final boardingHouseId = inquiry['boarding_house_id']?.toString();
        final apartmentId = inquiry['apartment_id']?.toString();
        if (boardingHouseId != null) boardingHouseIds.add(boardingHouseId);
        if (apartmentId != null) apartmentIds.add(apartmentId);
      }
      final propertyNames = <String, String>{};
      if (boardingHouseIds.isNotEmpty) {
        final properties = await _client
            .from('boarding_houses')
            .select('id,name')
            .inFilter('id', boardingHouseIds.toList());
        for (final property in properties) {
          propertyNames['${StudentPropertyCategory.boardingHouse.tableName}:${property['id']}'] =
              property['name']?.toString() ?? 'Boarding House';
        }
      }
      if (apartmentIds.isNotEmpty) {
        final properties = await _client
            .from('apartments')
            .select('id,name')
            .inFilter('id', apartmentIds.toList());
        for (final property in properties) {
          propertyNames['${StudentPropertyCategory.apartment.tableName}:${property['id']}'] =
              property['name']?.toString() ?? 'Apartment';
        }
      }
      if (mounted) {
        setState(() {
          _inquiries = rows;
          _inquiryPropertyNames = propertyNames;
          _isLoadingInquiries = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _inquiryError = error.toString();
          _isLoadingInquiries = false;
        });
      }
    }
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _isLoadingProfile = true;
        _profileError = null;
      });
    }
    try {
      final studentId = _studentId;
      if (studentId == null) {
        throw const FormatException(
          'Please sign in again to view your profile.',
        );
      }
      final profile = await _client
          .from('students')
          .select('full_name,email,student_number,contact_number')
          .eq('id', studentId)
          .maybeSingle();
      if (profile == null) {
        throw const FormatException('Your student profile could not be found.');
      }
      if (mounted) {
        setState(() {
          _profile = profile;
          _isLoadingProfile = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _profileError = error.toString();
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _refreshSelectedTab() async {
    switch (_selectedIndex) {
      case 0:
        await _loadExplore();
        if (_positionSubscription == null) await _startLocationTracking();
      case 1:
        await _loadSaved();
      case 2:
        await _loadInquiries();
      case 3:
        await _loadProfile();
    }
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index != 0) {
      final subscription = _positionSubscription;
      _positionSubscription = null;
      if (subscription != null) unawaited(subscription.cancel());
    }
    switch (index) {
      case 0:
        _loadExplore();
        if (_positionSubscription == null) _startLocationTracking();
      case 1:
        _loadSaved();
      case 2:
        _loadInquiries();
      case 3:
        _loadProfile();
    }
  }

  List<StudentProperty> get _filteredProperties {
    final center = _searchedLocation ?? _polanguiCenter;
    final properties = _properties.where((property) {
      if (_categoryFilter != null && property.category != _categoryFilter) {
        return false;
      }
      if (_verifiedOnly && !property.isVerified) return false;
      if (_maxPrice != null && property.monthlyPrice > _maxPrice!) return false;
      if (_nearbyRadiusMeters != null) {
        final distance = _distanceTo(property, center);
        if (distance == null || distance > _nearbyRadiusMeters!) return false;
      }
      return true;
    }).toList();
    properties.sort((first, second) {
      final firstDistance = _distanceTo(first, center);
      final secondDistance = _distanceTo(second, center);
      if (firstDistance == null) return secondDistance == null ? 0 : 1;
      if (secondDistance == null) return -1;
      return firstDistance.compareTo(secondDistance);
    });
    return properties;
  }

  Future<void> _changeMaxPrice() async {
    final controller = TextEditingController(
      text: _maxPrice?.toStringAsFixed(0) ?? '',
    );
    String? value;
    try {
      value = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Maximum monthly price'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Price in pesos',
              prefixText: '₱ ',
              hintText: 'Leave blank for any price',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: const Text('Clear'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Apply'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
    if (value == null || !mounted) return;
    if (value.isEmpty) {
      setState(() => _maxPrice = null);
      return;
    }
    final price = double.tryParse(value);
    if (price == null || !price.isFinite || price <= 0) {
      _showMessage('Enter a valid maximum price.');
      return;
    }
    setState(() => _maxPrice = price);
  }

  Future<void> _toggleBookmark(StudentProperty property) async {
    final studentId = _studentId;
    if (studentId == null) {
      _showMessage('Please sign in again to save properties.');
      return;
    }
    final shouldSave = !_bookmarkKeys.contains(property.key);
    setState(() {
      _updatingBookmarks.add(property.key);
      if (shouldSave) {
        _bookmarkKeys.add(property.key);
      } else {
        _bookmarkKeys.remove(property.key);
        _savedProperties.removeWhere((item) => item.key == property.key);
      }
    });

    try {
      final existing = await _client
          .from('bookmarks')
          .select('id')
          .eq('student_id', studentId)
          .eq(property.category.bookmarkColumn, property.id)
          .maybeSingle();
      if (shouldSave && existing == null) {
        await _client.from('bookmarks').insert({
          'student_id': studentId,
          'boarding_house_id':
              property.category == StudentPropertyCategory.boardingHouse
              ? property.id
              : null,
          'apartment_id': property.category == StudentPropertyCategory.apartment
              ? property.id
              : null,
        });
      } else if (!shouldSave && existing != null) {
        await _client
            .from('bookmarks')
            .delete()
            .eq('id', existing['id'].toString())
            .eq('student_id', studentId);
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          if (shouldSave) {
            _bookmarkKeys.remove(property.key);
          } else {
            _bookmarkKeys.add(property.key);
            if (_selectedIndex == 1 &&
                !_savedProperties.any((item) => item.key == property.key)) {
              _savedProperties.add(property);
            }
          }
        });
        _showMessage('Could not update saved properties: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingBookmarks.remove(property.key));
      }
    }
  }

  Future<void> _openDetails(StudentProperty property) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PropertyDetailScreen(
          property: property,
          isBookmarked: _bookmarkKeys.contains(property.key),
        ),
      ),
    );
    if (!mounted) return;
    await _loadExplore();
    if (_selectedIndex == 1) await _loadSaved();
  }

  Future<void> _signOut() async {
    try {
      await _client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on AuthException catch (error) {
      _showMessage(error.message);
    } on Exception catch (error) {
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Map Search', 'Saved', 'Inquiries', 'Profile'];
    return Scaffold(
      appBar: _isMapExpanded && _selectedIndex == 0
          ? null
          : AppBar(
              title: Text(titles[_selectedIndex]),
              actions: [
                if (_selectedIndex == 0)
                  TextButton.icon(
                    onPressed: () => setState(() => _isMapExpanded = true),
                    icon: const Icon(Icons.open_in_full),
                    label: const Text('Full Map'),
                  ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _refreshSelectedTab,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildExploreTab(),
          _buildSavedTab(),
          _buildInquiriesTab(),
          _buildProfileTab(),
        ],
      ),
      bottomNavigationBar: _isMapExpanded && _selectedIndex == 0
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.map_outlined),
                  selectedIcon: Icon(Icons.map),
                  label: 'Map Search',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border),
                  selectedIcon: Icon(Icons.bookmark),
                  label: 'Saved',
                ),
                NavigationDestination(
                  icon: Icon(Icons.mark_email_unread_outlined),
                  selectedIcon: Icon(Icons.mark_email_read_outlined),
                  label: 'Inquiries',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }

  Widget _buildExploreTab() {
    if (_isLoadingExplore) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_exploreError != null) {
      return _StudentErrorPanel(message: _exploreError!, onRetry: _loadExplore);
    }
    final properties = _filteredProperties;
    if (!_isMapExpanded) {
      return Column(
        children: [
          _buildExploreSearchPanel(),
          if (_locationPrompt != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _buildLocationPrompt(),
            ),
          Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: SizedBox(
              height: 210,
              child: Stack(
                children: [
                  Positioned.fill(child: _buildInteractiveMap(properties)),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: FilledButton.tonalIcon(
                      onPressed: _centerOnMyLocation,
                      icon: _isLocationLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: const Text('My Location'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildPropertyList(properties)),
        ],
      );
    }

    final safeArea = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned.fill(child: _buildInteractiveMap(properties)),
        Positioned(
          top: safeArea.top + 10,
          left: 12,
          right: 12,
          child: _buildExploreSearchPanel(),
        ),
        if (_locationPrompt != null)
          Positioned(
            left: 16,
            right: 16,
            top: safeArea.top + 160,
            child: _buildLocationPrompt(),
          ),
        if (_selectedMapProperty case final selected?)
          Positioned(
            left: 12,
            right: 12,
            bottom: safeArea.bottom + 44,
            child: _buildMapPreview(selected),
          ),
        Positioned(
          left: 16,
          bottom: safeArea.bottom + (_selectedMapProperty == null ? 16 : 236),
          child: FilledButton.tonalIcon(
            onPressed: _centerOnMyLocation,
            icon: _isLocationLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: const Text('My Location'),
          ),
        ),
        Positioned(
          left: 16,
          bottom: safeArea.bottom + (_selectedMapProperty == null ? 76 : 296),
          child: _buildMapExpansionToggle(),
        ),
      ],
    );
  }

  Widget _buildInteractiveMap(List<StudentProperty> properties) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _searchedLocation ?? _polanguiCenter,
        initialZoom: 14,
        onMapReady: _onMapReady,
        onTap: (_, _) => setState(() => _selectedMapProperty = null),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.dormrent.app',
        ),
        MarkerLayer(markers: _buildPropertyMarkers(properties)),
        const RichAttributionWidget(
          attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
        ),
      ],
    );
  }

  Widget _buildMapExpansionToggle() {
    final expanded = _isMapExpanded;
    return FilledButton.icon(
      onPressed: () => setState(() => _isMapExpanded = !expanded),
      icon: Icon(expanded ? Icons.close_fullscreen : Icons.open_in_full),
      label: Text(expanded ? 'Close Full Map' : 'Open Full Map'),
      style: FilledButton.styleFrom(
        elevation: 4,
        shape: const StadiumBorder(),
        shadowColor: Colors.black38,
      ),
    );
  }

  Widget _buildExploreSearchPanel() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submitLocationSearch(),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText:
                          'Search barangay, street, or landmark in Polangui...',
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: _clearLocationSearch,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  tooltip: 'Search',
                  onPressed: _isSearchingLocation
                      ? null
                      : _submitLocationSearch,
                  icon: _isSearchingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _radiusChip('All Polangui', null),
                  _radiusChip('Within 500m', 500),
                  _radiusChip('Within 1km', 1000),
                  _radiusChip('Within 2km', 2000),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryFilter == null,
                      onSelected: (_) => setState(() => _categoryFilter = null),
                    ),
                  ),
                  for (final category in StudentPropertyCategory.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(category.label),
                        selected: _categoryFilter == category,
                        onSelected: (_) =>
                            setState(() => _categoryFilter = category),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FilterChip(
                      label: const Text('Verified Only'),
                      selected: _verifiedOnly,
                      avatar: const Icon(Icons.verified_outlined, size: 18),
                      onSelected: (selected) =>
                          setState(() => _verifiedOnly = selected),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ActionChip(
                      avatar: const Icon(Icons.payments_outlined, size: 18),
                      label: Text(
                        _maxPrice == null
                            ? 'Max Price'
                            : 'Max ₱${_maxPrice!.toStringAsFixed(0)}',
                      ),
                      onPressed: _changeMaxPrice,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _radiusChip(String label, int? radius) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: ChoiceChip(
        label: Text(label),
        selected: _nearbyRadiusMeters == radius,
        onSelected: (_) => setState(() => _nearbyRadiusMeters = radius),
      ),
    );
  }

  Widget _buildPropertyList(List<StudentProperty> properties) {
    if (properties.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadExplore,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 110),
            _StudentEmptyPanel(
              icon: Icons.search_off,
              title: 'No matching places',
              message: 'Try adjusting your search or filters.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadExplore,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: properties.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final property = properties[index];
          return _StudentPropertyCard(
            property: property,
            isBookmarked: _bookmarkKeys.contains(property.key),
            isUpdatingBookmark: _updatingBookmarks.contains(property.key),
            isMapSelected: _selectedMapProperty?.key == property.key,
            onTap: () => _selectMapProperty(property),
            onMap: () => _selectMapProperty(property),
            onDetails: () => _openDetails(property),
            onBookmark: () => _toggleBookmark(property),
          );
        },
      ),
    );
  }

  List<Marker> _buildPropertyMarkers(List<StudentProperty> properties) {
    final markers = <Marker>[];
    for (final property in properties) {
      final point = _propertyPoint(property);
      if (point == null) continue;
      final isSelected = _selectedMapProperty?.key == property.key;
      markers.add(
        Marker(
          point: point,
          width: 54,
          height: 54,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectMapProperty(property),
            child: Icon(
              Icons.location_on,
              color: isSelected
                  ? Theme.of(context).colorScheme.secondary
                  : Theme.of(context).colorScheme.primary,
              size: isSelected ? 50 : 42,
            ),
          ),
        ),
      );
    }
    final position = _currentPosition;
    if (position != null) {
      markers.add(
        Marker(
          point: LatLng(position.latitude, position.longitude),
          width: 112,
          height: 72,
          alignment: Alignment.bottomCenter,
          child: const _PulsingLocationMarker(),
        ),
      );
    }
    final searchedLocation = _searchedLocation;
    if (searchedLocation != null) {
      markers.add(
        Marker(
          point: searchedLocation,
          width: 112,
          height: 64,
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFD1C4E9)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    'Searched Location',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF1565C0),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Icon(Icons.location_on, color: Color(0xFF1976D2), size: 38),
            ],
          ),
        ),
      );
    }
    return markers;
  }

  void _onMapReady() {
    _mapReady = true;
    final selectedPoint = _selectedMapProperty == null
        ? null
        : _propertyPoint(_selectedMapProperty!);
    final location = _searchedLocation;
    final position = _currentPosition;
    if (selectedPoint != null) {
      _mapController.move(selectedPoint, 16);
    } else if (location != null) {
      _mapController.move(location, 16);
    } else if (position != null) {
      _mapController.move(LatLng(position.latitude, position.longitude), 15);
    }
  }

  void _selectMapProperty(StudentProperty property) {
    setState(() => _selectedMapProperty = property);
    final point = _propertyPoint(property);
    if (_mapReady && point != null) _mapController.move(point, 16);
  }

  Widget _buildMapPreview(StudentProperty property) {
    final position = _currentPosition;
    final userPoint = position == null
        ? null
        : LatLng(position.latitude, position.longitude);
    final searchPoint = _searchedLocation ?? _polanguiCenter;
    final imageUrls = property.imageUrls;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: imageUrls.isEmpty
                        ? const ColoredBox(
                            color: _softViolet,
                            child: Icon(Icons.home_work_outlined),
                          )
                        : Image.network(
                            imageUrls.first,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: _softViolet,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        property.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              property.category.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          if (property.isVerified) ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.verified,
                              size: 16,
                              color: Color(0xFF7E57C2),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Verified',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₱${property.monthlyPrice.toStringAsFixed(2)} / month',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close property preview',
                  onPressed: () => setState(() => _selectedMapProperty = null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'From you: ${_distanceLabel(_distanceTo(property, userPoint))}'
              '  ·  From ${_searchedLocationLabel ?? 'BU Polangui'}: '
              '${_distanceLabel(_distanceTo(property, searchPoint))}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _openDetails(property),
              child: const Text('View Details & Inquire'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationPrompt() {
    final permissionDeniedForever =
        _locationPermission == LocationPermission.deniedForever;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              Icons.location_disabled_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _locationPrompt ?? 'Enable location to see your position.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: _isLocationLoading ? null : _enableLocation,
              child: Text(
                permissionDeniedForever
                    ? (kIsWeb ? 'Retry Location' : 'App Settings')
                    : 'Enable Location',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedTab() {
    if (_isLoadingSaved) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_savedError != null) {
      return _StudentErrorPanel(message: _savedError!, onRetry: _loadSaved);
    }
    if (_savedProperties.isEmpty) {
      return const _StudentEmptyPanel(
        icon: Icons.bookmark_border,
        title: 'No saved properties',
        message: 'Bookmark a place in Explore to find it here later.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadSaved,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _savedProperties.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final property = _savedProperties[index];
          return _StudentPropertyCard(
            property: property,
            isBookmarked: _bookmarkKeys.contains(property.key),
            isUpdatingBookmark: _updatingBookmarks.contains(property.key),
            onTap: () => _openDetails(property),
            onBookmark: () => _toggleBookmark(property),
          );
        },
      ),
    );
  }

  Widget _buildInquiriesTab() {
    if (_isLoadingInquiries) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_inquiryError != null) {
      return _StudentErrorPanel(
        message: _inquiryError!,
        onRetry: _loadInquiries,
      );
    }
    if (_inquiries.isEmpty) {
      return const _StudentEmptyPanel(
        icon: Icons.mark_email_unread_outlined,
        title: 'No inquiries yet',
        message: 'Messages you send to property owners will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadInquiries,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _inquiries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final inquiry = _inquiries[index];
          final boardingHouseId = inquiry['boarding_house_id']?.toString();
          final apartmentId = inquiry['apartment_id']?.toString();
          final propertyKey = boardingHouseId != null
              ? '${StudentPropertyCategory.boardingHouse.tableName}:$boardingHouseId'
              : apartmentId != null
              ? '${StudentPropertyCategory.apartment.tableName}:$apartmentId'
              : '';
          final status = inquiry['status']?.toString().toLowerCase();
          final replied = status == 'replied';
          final ownerReply = inquiry['owner_reply']?.toString();
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _inquiryPropertyNames[propertyKey] ?? 'Property',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      _StudentStatusBadge(
                        label: replied ? 'Replied' : 'Pending',
                        positive: replied,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(inquiry['message']?.toString() ?? ''),
                  if (ownerReply != null && ownerReply.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('Owner reply: $ownerReply'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileTab() {
    if (_isLoadingProfile) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_profileError != null) {
      return _StudentErrorPanel(message: _profileError!, onRetry: _loadProfile);
    }
    final profile = _profile;
    if (profile == null) {
      return _StudentErrorPanel(
        message: 'Your profile could not be loaded.',
        onRetry: _loadProfile,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 16),
        CircleAvatar(
          radius: 42,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.person,
            size: 42,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          profile['full_name']?.toString() ?? 'Student',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              _StudentProfileField(
                icon: Icons.email_outlined,
                label: 'Email',
                value: profile['email']?.toString(),
              ),
              if ((profile['student_number']?.toString().trim() ?? '')
                  .isNotEmpty) ...[
                const Divider(height: 1, indent: 56),
                _StudentProfileField(
                  icon: Icons.school_outlined,
                  label: 'Student number',
                  value: profile['student_number'].toString(),
                ),
              ],
              const Divider(height: 1, indent: 56),
              _StudentProfileField(
                icon: Icons.phone_outlined,
                label: 'Contact number',
                value: profile['contact_number']?.toString(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    );
  }
}

class _PulsingLocationMarker extends StatefulWidget {
  const _PulsingLocationMarker();

  @override
  State<_PulsingLocationMarker> createState() => _PulsingLocationMarkerState();
}

class _PulsingLocationMarkerState extends State<_PulsingLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD1C4E9)),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Text(
              'You are here',
              style: TextStyle(
                color: Color(0xFF1565C0),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: 42,
          height: 42,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 0.8 + _controller.value * 0.5,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0x443F8CFF),
                    ),
                  ),
                ),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1976D2),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(color: Color(0x55000000), blurRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudentPropertyCard extends StatelessWidget {
  const _StudentPropertyCard({
    required this.property,
    required this.isBookmarked,
    required this.isUpdatingBookmark,
    required this.onTap,
    required this.onBookmark,
    this.isMapSelected = false,
    this.onMap,
    this.onDetails,
  });

  static const _universityLatitude = 13.2923;
  static const _universityLongitude = 123.4856;

  final StudentProperty property;
  final bool isBookmarked;
  final bool isUpdatingBookmark;
  final VoidCallback onTap;
  final VoidCallback onBookmark;
  final bool isMapSelected;
  final VoidCallback? onMap;
  final VoidCallback? onDetails;

  String get _distanceLabel {
    final latitude = property.latitude;
    final longitude = property.longitude;
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return 'Distance unavailable';
    }
    final meters = Geolocator.distanceBetween(
      _universityLatitude,
      _universityLongitude,
      latitude,
      longitude,
    );
    return meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km from BU Polangui'
        : '${meters.round()} m from BU Polangui';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final imageUrls = property.imageUrls;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: isMapSelected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colors.primary, width: 2),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 176,
              width: double.infinity,
              child: imageUrls.isEmpty
                  ? _StudentPhotoFallback(color: colors.surfaceContainerHigh)
                  : Image.network(
                      imageUrls.first,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return _StudentPhotoFallback(
                          color: colors.surfaceContainerHigh,
                          loading: true,
                        );
                      },
                      errorBuilder: (_, _, _) => _StudentPhotoFallback(
                        color: colors.surfaceContainerHigh,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StudentCategoryBadge(label: property.category.label),
                      if (property.isVerified) ...[
                        const SizedBox(width: 8),
                        const _StudentStatusBadge(
                          label: 'Verified',
                          positive: true,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    property.name,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '₱${property.monthlyPrice.toStringAsFixed(2)} / month',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${property.roomType} · ${property.availableUnits} '
                    '${property.category == StudentPropertyCategory.boardingHouse ? 'rooms' : 'units'} available',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(
                        Icons.near_me_outlined,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _distanceLabel,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (onMap != null)
                        IconButton(
                          tooltip: 'Show on map',
                          visualDensity: VisualDensity.compact,
                          onPressed: onMap,
                          icon: const Icon(Icons.map_outlined),
                        ),
                      if (isUpdatingBookmark)
                        const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          tooltip: isBookmarked
                              ? 'Remove bookmark'
                              : 'Save property',
                          visualDensity: VisualDensity.compact,
                          onPressed: onBookmark,
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            color: isBookmarked ? colors.primary : null,
                          ),
                        ),
                    ],
                  ),
                  if (property.address.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(child: Text(property.address)),
                      ],
                    ),
                  if (onDetails != null) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: onDetails,
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View Details & Inquire'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentPhotoFallback extends StatelessWidget {
  const _StudentPhotoFallback({required this.color, this.loading = false});

  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Icon(
                Icons.home_work_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
      ),
    );
  }
}

class _StudentCategoryBadge extends StatelessWidget {
  const _StudentCategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _StudentStatusBadge extends StatelessWidget {
  const _StudentStatusBadge({required this.label, required this.positive});

  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: positive ? colors.tertiaryContainer : colors.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: positive
                ? colors.onTertiaryContainer
                : colors.onErrorContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _StudentProfileField extends StatelessWidget {
  const _StudentProfileField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value?.isNotEmpty == true ? value! : 'Not provided'),
    );
  }
}

class _StudentEmptyPanel extends StatelessWidget {
  const _StudentEmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _StudentErrorPanel extends StatelessWidget {
  const _StudentErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

enum PropertyCategory {
  boardingHouse,
  apartment;

  String get tableName => switch (this) {
    PropertyCategory.boardingHouse => 'boarding_houses',
    PropertyCategory.apartment => 'apartments',
  };

  String get label => switch (this) {
    PropertyCategory.boardingHouse => 'Boarding House',
    PropertyCategory.apartment => 'Apartment',
  };

  String get inventoryColumn => switch (this) {
    PropertyCategory.boardingHouse => 'available_rooms',
    PropertyCategory.apartment => 'available_units',
  };
}

class OwnerProperty {
  const OwnerProperty({required this.category, required this.data});

  factory OwnerProperty.fromMap(
    PropertyCategory category,
    Map<String, dynamic> data,
  ) {
    return OwnerProperty(category: category, data: Map.of(data));
  }

  final PropertyCategory category;
  final Map<String, dynamic> data;

  String get id => data['id'].toString();
  String get name => data['name']?.toString() ?? 'Untitled property';
  String get description => data['description']?.toString() ?? '';
  String get address => data['address']?.toString() ?? '';
  String get roomType => data['room_type']?.toString() ?? '';
  double get monthlyPrice =>
      (data['monthly_price'] as num?)?.toDouble() ??
      double.tryParse(data['monthly_price']?.toString() ?? '') ??
      0;
  bool get isVerified => data['is_verified'] == true;
  bool get isAvailable => data['is_available'] == true;
  int get availableUnits =>
      (data[category.inventoryColumn] as num?)?.toInt() ??
      int.tryParse(data[category.inventoryColumn]?.toString() ?? '') ??
      0;
  List<String> get imageUrls =>
      (data['image_urls'] as List? ?? const []).whereType<String>().toList();
}

class PropertyFormScreen extends StatefulWidget {
  const PropertyFormScreen({super.key, this.property});

  final OwnerProperty? property;

  @override
  State<PropertyFormScreen> createState() => _PropertyFormScreenState();
}

class _PropertyFormScreenState extends State<PropertyFormScreen> {
  static const _roomTypes = [
    'Single Room',
    'Shared / Bedspace',
    'Studio Unit',
    '1-Bedroom',
    '2-Bedroom',
  ];
  static const _amenities = [
    'Wi-Fi',
    'Aircon',
    'Private CR',
    'Shared CR',
    'Kitchen Access',
    'Laundry Area',
    'Parking',
    'CCTV / Security',
    'Curfew-Free',
    'Water & Electric Included',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceController = TextEditingController();
  final _inventoryController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final MapController _propertyMapController = MapController();
  final _picker = ImagePicker();
  final Set<String> _selectedAmenities = {};
  final List<String> _existingImageUrls = [];
  final List<_PickedPropertyImage> _newImages = [];

  late PropertyCategory _category;
  String? _roomType;
  bool _isSaving = false;
  bool _isGettingLocation = false;
  bool _propertyMapReady = false;

  bool get _isEditing => widget.property != null;

  @override
  void initState() {
    super.initState();
    final property = widget.property;
    _category = property?.category ?? PropertyCategory.boardingHouse;
    _nameController.text = property?.name == 'Untitled property'
        ? ''
        : property?.name ?? '';
    _descriptionController.text = property?.description ?? '';
    _addressController.text = property?.address ?? '';
    _priceController.text = property == null
        ? ''
        : property.monthlyPrice.toStringAsFixed(2);
    _inventoryController.text = property?.availableUnits.toString() ?? '1';
    _latitudeController.text =
        property?.data['latitude']?.toString() ?? '13.2923';
    _longitudeController.text =
        property?.data['longitude']?.toString() ?? '123.4856';
    final existingRoomType = property?.roomType;
    _roomType = _roomTypes.contains(existingRoomType) ? existingRoomType : null;
    _selectedAmenities.addAll(
      (property?.data['amenities'] as List? ?? const []).whereType<String>(),
    );
    _existingImageUrls.addAll(property?.imageUrls ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _inventoryController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;
      final picked = <_PickedPropertyImage>[];
      for (final file in files) {
        picked.add(_PickedPropertyImage(file, await file.readAsBytes()));
      }
      if (mounted) setState(() => _newImages.addAll(picked));
    } on Exception catch (error) {
      _showMessage('Could not select photos: $error');
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const FormatException(
          'Location services are unavailable. Enter coordinates manually.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const FormatException(
          'Location permission was denied. Enter coordinates manually.',
        );
      }
      final position = await Geolocator.getCurrentPosition().timeout(
        const Duration(seconds: 15),
      );
      if (!mounted) return;
      setState(() {
        _latitudeController.text = position.latitude.toStringAsFixed(6);
        _longitudeController.text = position.longitude.toStringAsFixed(6);
      });
      if (_propertyMapReady) {
        _propertyMapController.move(
          LatLng(position.latitude, position.longitude),
          16,
        );
      }
    } on TimeoutException {
      _showMessage('Could not get your location in time. Enter it manually.');
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on Exception catch (error) {
      _showMessage(
        'GPS is unavailable on this device. Enter coordinates manually. ($error)',
      );
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  Future<List<String>> _uploadNewImages(String ownerId) async {
    final storage = Supabase.instance.client.storage.from('property-images');
    final urls = <String>[];
    var timestamp = DateTime.now().microsecondsSinceEpoch;
    for (final image in _newImages) {
      final safeFilename = image.file.name.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final filename = safeFilename.isEmpty ? 'photo.jpg' : safeFilename;
      final currentTimestamp = DateTime.now().microsecondsSinceEpoch;
      timestamp = currentTimestamp > timestamp
          ? currentTimestamp
          : timestamp + 1;
      final path = '$ownerId/${timestamp}_$filename';
      await storage.uploadBinary(
        path,
        image.bytes,
        fileOptions: FileOptions(contentType: image.file.mimeType),
      );
      urls.add(storage.getPublicUrl(path));
    }
    return urls;
  }

  Future<void> _saveProperty() async {
    if (!_formKey.currentState!.validate()) return;
    final ownerId = Supabase.instance.client.auth.currentUser?.id;
    if (ownerId == null) {
      _showMessage('Please sign in again before saving a property.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final imageUrls = [
        ..._existingImageUrls,
        ...await _uploadNewImages(ownerId),
      ];
      final payload = <String, dynamic>{
        'owner_id': ownerId,
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'address': _addressController.text.trim(),
        'monthly_price': double.parse(_priceController.text.trim()),
        'room_type': _roomType,
        _category.inventoryColumn: int.parse(_inventoryController.text.trim()),
        'amenities': _selectedAmenities.toList(),
        'latitude': double.parse(_latitudeController.text.trim()),
        'longitude': double.parse(_longitudeController.text.trim()),
        'image_urls': imageUrls,
      };
      final client = Supabase.instance.client;
      if (_isEditing) {
        final updated = await client
            .from(_category.tableName)
            .update(payload..remove('owner_id'))
            .eq('id', widget.property!.id)
            .eq('owner_id', ownerId)
            .select('id')
            .maybeSingle();
        if (updated == null) {
          throw const FormatException(
            'The property was not updated. Check that you still own this listing.',
          );
        }
      } else {
        payload['is_available'] = true;
        await client.from(_category.tableName).insert(payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception catch (error) {
      _showMessage('Could not save property: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _requiredText(String? value) {
    return value == null || value.trim().isEmpty
        ? 'This field is required.'
        : null;
  }

  String? _validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null || !price.isFinite || price <= 0) {
      return 'Enter a valid monthly price.';
    }
    return null;
  }

  String? _validateInventory(String? value) {
    final count = int.tryParse(value?.trim() ?? '');
    if (count == null || count < 0) return 'Enter a whole number (0 or more).';
    return null;
  }

  String? _validateCoordinate(
    String? value, {
    required double min,
    required double max,
  }) {
    final coordinate = double.tryParse(value?.trim() ?? '');
    if (coordinate == null ||
        !coordinate.isFinite ||
        coordinate < min ||
        coordinate > max) {
      return 'Enter a valid coordinate.';
    }
    return null;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit property' : 'Add property'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Text(
                    _isEditing ? 'Update your listing' : 'List a property',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add accurate details so students can find the right place.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  _buildCategorySelector(),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Property name',
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                    validator: _requiredText,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                    ),
                    validator: _requiredText,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: _requiredText,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Monthly price (₱)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: _validatePrice,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _roomType,
                    decoration: const InputDecoration(
                      labelText: 'Room type',
                      prefixIcon: Icon(Icons.bed_outlined),
                    ),
                    items: _roomTypes
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (value) => setState(() => _roomType = value),
                    validator: (value) =>
                        value == null ? 'Select a room type.' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _inventoryController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _category == PropertyCategory.boardingHouse
                          ? 'Available rooms'
                          : 'Available units',
                      prefixIcon: const Icon(Icons.meeting_room_outlined),
                    ),
                    validator: _validateInventory,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Amenities',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _amenities
                        .map(
                          (amenity) => FilterChip(
                            label: Text(amenity),
                            selected: _selectedAmenities.contains(amenity),
                            onSelected: _isSaving
                                ? null
                                : (selected) {
                                    setState(() {
                                      if (selected) {
                                        _selectedAmenities.add(amenity);
                                      } else {
                                        _selectedAmenities.remove(amenity);
                                      }
                                    });
                                  },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Location',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latitudeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Latitude',
                          ),
                          validator: (value) =>
                              _validateCoordinate(value, min: -90, max: 90),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _longitudeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Longitude',
                          ),
                          validator: (value) =>
                              _validateCoordinate(value, min: -180, max: 180),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tap the map to pin your property location.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  _buildPropertyLocationMap(),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isGettingLocation || _isSaving
                        ? null
                        : _useCurrentLocation,
                    icon: _isGettingLocation
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Use My Current GPS'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Property photos',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select multiple photos. The first photo is used as the cover.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _buildImagePicker(),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveProperty,
                    icon: _isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Saving...' : 'Save property'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  LatLng get _formMapCenter {
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return _polanguiCenter;
    }
    return LatLng(latitude, longitude);
  }

  Widget _buildPropertyLocationMap() {
    final point = _formMapCenter;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 230,
        child: FlutterMap(
          mapController: _propertyMapController,
          options: MapOptions(
            initialCenter: point,
            initialZoom: 15,
            onMapReady: () => _propertyMapReady = true,
            onTap: (_, selectedPoint) {
              setState(() {
                _latitudeController.text = selectedPoint.latitude
                    .toStringAsFixed(6);
                _longitudeController.text = selectedPoint.longitude
                    .toStringAsFixed(6);
              });
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.dormrent.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 48,
                  height: 48,
                  alignment: Alignment.bottomCenter,
                  child: const Icon(
                    Icons.location_on,
                    color: Color(0xFF7E57C2),
                    size: 42,
                  ),
                ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    if (_isEditing) {
      return InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Property category',
          prefixIcon: Icon(Icons.category_outlined),
        ),
        child: Text(_category.label),
      );
    }
    return DropdownButtonFormField<PropertyCategory>(
      initialValue: _category,
      decoration: const InputDecoration(
        labelText: 'Property category',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: PropertyCategory.values
          .map(
            (category) =>
                DropdownMenuItem(value: category, child: Text(category.label)),
          )
          .toList(),
      onChanged: _isSaving
          ? null
          : (category) {
              if (category != null) setState(() => _category = category);
            },
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Choose photos'),
        ),
        if (_existingImageUrls.isNotEmpty || _newImages.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 112,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var index = 0; index < _existingImageUrls.length; index++)
                  _ImagePreview(
                    image: Image.network(
                      _existingImageUrls[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    ),
                    onRemove: _isSaving
                        ? null
                        : () => setState(
                            () => _existingImageUrls.removeAt(index),
                          ),
                  ),
                for (var index = 0; index < _newImages.length; index++)
                  _ImagePreview(
                    image: Image.memory(
                      _newImages[index].bytes,
                      fit: BoxFit.cover,
                    ),
                    onRemove: _isSaving
                        ? null
                        : () => setState(() => _newImages.removeAt(index)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PickedPropertyImage {
  const _PickedPropertyImage(this.file, this.bytes);

  final XFile file;
  final Uint8List bytes;
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.image, required this.onRemove});

  final Widget image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      margin: const EdgeInsets.only(right: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          image,
          Positioned(
            top: 4,
            right: 4,
            child: IconButton.filledTonal(
              tooltip: 'Remove photo',
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _selectedIndex = 0;
  bool _isLoadingProperties = true;
  bool _isLoadingInquiries = false;
  bool _isLoadingProfile = false;
  String? _propertyError;
  String? _inquiryError;
  String? _profileError;
  List<OwnerProperty> _properties = [];
  List<Map<String, dynamic>> _inquiries = [];
  Map<String, dynamic>? _profile;
  final Set<String> _updatingAvailability = {};
  final Set<String> _replyingTo = {};

  SupabaseClient get _client => Supabase.instance.client;
  String? get _ownerId => _client.auth.currentUser?.id;
  String _propertyKey(OwnerProperty property) =>
      '${property.category.tableName}:${property.id}';

  @override
  void initState() {
    super.initState();
    _loadProperties();
  }

  Future<void> _loadProperties() async {
    if (mounted) {
      setState(() {
        _isLoadingProperties = true;
        _propertyError = null;
      });
    }

    try {
      final ownerId = _ownerId;
      if (ownerId == null) {
        throw const FormatException(
          'Please sign in again to view your properties.',
        );
      }

      final results = await Future.wait([
        _client.from('boarding_houses').select().eq('owner_id', ownerId),
        _client.from('apartments').select().eq('owner_id', ownerId),
      ]);
      final properties = <OwnerProperty>[
        ...(results[0] as List<dynamic>).whereType<Map<String, dynamic>>().map(
          (row) => OwnerProperty.fromMap(PropertyCategory.boardingHouse, row),
        ),
        ...(results[1] as List<dynamic>).whereType<Map<String, dynamic>>().map(
          (row) => OwnerProperty.fromMap(PropertyCategory.apartment, row),
        ),
      ];
      properties.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      if (mounted) {
        setState(() {
          _properties = properties;
          _isLoadingProperties = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _propertyError = error.toString();
          _isLoadingProperties = false;
        });
      }
    }
  }

  Future<void> _loadInquiries() async {
    if (mounted) {
      setState(() {
        _isLoadingInquiries = true;
        _inquiryError = null;
      });
    }
    try {
      final ownerId = _ownerId;
      if (ownerId == null) {
        throw const FormatException('Please sign in again to view inquiries.');
      }
      final rows = await _client
          .from('inquiries')
          .select()
          .eq('owner_id', ownerId)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _inquiries = rows;
          _isLoadingInquiries = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _inquiryError = error.toString();
          _isLoadingInquiries = false;
        });
      }
    }
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _isLoadingProfile = true;
        _profileError = null;
      });
    }
    try {
      final ownerId = _ownerId;
      if (ownerId == null) {
        throw const FormatException(
          'Please sign in again to view your profile.',
        );
      }
      final profile = await _client
          .from('property_owners')
          .select('full_name,email,contact_number')
          .eq('id', ownerId)
          .maybeSingle();
      if (profile == null) {
        throw const FormatException(
          'Your property owner profile could not be found.',
        );
      }
      if (mounted) {
        setState(() {
          _profile = profile;
          _isLoadingProfile = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _profileError = error.toString();
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _refreshSelectedTab() async {
    switch (_selectedIndex) {
      case 0:
        await _loadProperties();
      case 1:
        await _loadInquiries();
      case 2:
        await _loadProfile();
    }
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index == 1) _loadInquiries();
    if (index == 2) _loadProfile();
  }

  Future<void> _openPropertyForm({OwnerProperty? property}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PropertyFormScreen(property: property),
      ),
    );
    if (saved == true) await _loadProperties();
  }

  Future<void> _setAvailability(OwnerProperty property, bool value) async {
    final ownerId = _ownerId;
    if (ownerId == null) {
      _showMessage('Please sign in again to update availability.');
      return;
    }
    final previous = property.isAvailable;
    setState(() {
      _updatingAvailability.add(_propertyKey(property));
      property.data['is_available'] = value;
    });
    try {
      final updated = await _client
          .from(property.category.tableName)
          .update({'is_available': value})
          .eq('id', property.id)
          .eq('owner_id', ownerId)
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw const FormatException(
          'The property was not updated. Check that you still own this listing.',
        );
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => property.data['is_available'] = previous);
        _showMessage('Could not update availability: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingAvailability.remove(_propertyKey(property)));
      }
    }
  }

  Future<void> _deleteProperty(OwnerProperty property) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete property?'),
        content: Text(
          '“${property.name}” will be permanently removed from your listings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    final ownerId = _ownerId;
    if (ownerId == null) {
      _showMessage('Please sign in again to delete this property.');
      return;
    }
    try {
      final deleted = await _client
          .from(property.category.tableName)
          .delete()
          .eq('id', property.id)
          .eq('owner_id', ownerId)
          .select('id')
          .maybeSingle();
      if (deleted == null) {
        throw const FormatException(
          'The property was not deleted. Check that you still own this listing.',
        );
      }
      if (mounted) {
        setState(() {
          _properties.removeWhere(
            (item) => _propertyKey(item) == _propertyKey(property),
          );
        });
        _showMessage('Property deleted.');
      }
    } on Exception catch (error) {
      _showMessage('Could not delete property: $error');
    }
  }

  Future<void> _replyToInquiry(Map<String, dynamic> inquiry) async {
    final inquiryId = inquiry['id']?.toString();
    final ownerId = _ownerId;
    if (inquiryId == null || ownerId == null) {
      _showMessage(
        'This inquiry could not be replied to. Please sign in again.',
      );
      return;
    }

    final controller = TextEditingController(
      text: inquiry['owner_reply']?.toString() ?? '',
    );
    String? reply;
    try {
      reply = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reply to inquiry'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Your reply',
              hintText: 'Write a message to the student',
              alignLabelWithHint: true,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Send reply'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
    if (reply == null) return;
    if (reply.trim().isEmpty) {
      _showMessage('Enter a reply before sending.');
      return;
    }

    setState(() => _replyingTo.add(inquiryId));
    try {
      final updated = await _client
          .from('inquiries')
          .update({
            'owner_reply': reply.trim(),
            'status': 'Replied',
            'replied_at': DateTime.now().toIso8601String(),
          })
          .eq('id', inquiryId)
          .eq('owner_id', ownerId)
          .select()
          .maybeSingle();
      if (updated == null) {
        throw const FormatException(
          'The inquiry was not updated. Check that it belongs to your account.',
        );
      }
      if (mounted) {
        setState(() {
          final index = _inquiries.indexWhere(
            (item) => item['id']?.toString() == inquiryId,
          );
          if (index >= 0) _inquiries[index] = updated;
        });
        _showMessage('Reply sent.');
      }
    } on Exception catch (error) {
      _showMessage('Could not send reply: $error');
    } finally {
      if (mounted) setState(() => _replyingTo.remove(inquiryId));
    }
  }

  Future<void> _signOut() async {
    try {
      await _client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on AuthException catch (error) {
      _showMessage(error.message);
    } on Exception catch (error) {
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['My Properties', 'Inquiries', 'Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshSelectedTab,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildPropertiesTab(),
          _buildInquiriesTab(),
          _buildProfileTab(),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openPropertyForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add property'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_work_outlined),
            selectedIcon: Icon(Icons.home_work),
            label: 'My Properties',
          ),
          NavigationDestination(
            icon: Icon(Icons.mark_email_unread_outlined),
            selectedIcon: Icon(Icons.mark_email_read_outlined),
            label: 'Inquiries',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildPropertiesTab() {
    if (_isLoadingProperties) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_propertyError != null) {
      return _ErrorPanel(message: _propertyError!, onRetry: _loadProperties);
    }
    if (_properties.isEmpty) {
      return const _EmptyPanel(
        icon: Icons.apartment_outlined,
        title: 'No properties yet',
        message: 'Add your first boarding house or apartment to get started.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadProperties,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _properties.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final property = _properties[index];
          return _PropertyCard(
            property: property,
            availabilityUpdating: _updatingAvailability.contains(
              _propertyKey(property),
            ),
            onAvailabilityChanged: (value) => _setAvailability(property, value),
            onEdit: () => _openPropertyForm(property: property),
            onDelete: () => _deleteProperty(property),
          );
        },
      ),
    );
  }

  Widget _buildInquiriesTab() {
    if (_isLoadingInquiries) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_inquiryError != null) {
      return _ErrorPanel(message: _inquiryError!, onRetry: _loadInquiries);
    }
    if (_inquiries.isEmpty) {
      return const _EmptyPanel(
        icon: Icons.mark_email_unread_outlined,
        title: 'No inquiries yet',
        message: 'New messages about your properties will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadInquiries,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _inquiries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final inquiry = _inquiries[index];
          final id = inquiry['id']?.toString() ?? '';
          final replied =
              inquiry['status']?.toString().toLowerCase() == 'replied';
          final message = inquiry['message']?.toString() ?? '';
          final ownerReply = inquiry['owner_reply']?.toString();
          final createdAt = DateTime.tryParse(
            inquiry['created_at']?.toString() ?? '',
          );
          return Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Inquiry${createdAt == null ? '' : ' · ${createdAt.toLocal().toString().substring(0, 16)}'}',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                      _StatusBadge(
                        label: replied ? 'Replied' : 'Pending',
                        positive: replied,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(message, style: Theme.of(context).textTheme.bodyLarge),
                  if (ownerReply != null && ownerReply.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('Your reply: $ownerReply'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _replyingTo.contains(id)
                          ? null
                          : () => _replyToInquiry(inquiry),
                      icon: _replyingTo.contains(id)
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.reply),
                      label: Text(replied ? 'Update reply' : 'Quick reply'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileTab() {
    if (_isLoadingProfile) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_profileError != null) {
      return _ErrorPanel(message: _profileError!, onRetry: _loadProfile);
    }
    final profile = _profile;
    if (profile == null) {
      return _ErrorPanel(
        message: 'Your profile could not be loaded.',
        onRetry: _loadProfile,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 16),
        CircleAvatar(
          radius: 42,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.person,
            size: 42,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          profile['full_name']?.toString() ?? 'Property owner',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text(profile['email']?.toString() ?? 'Not provided'),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Contact number'),
                subtitle: Text(
                  profile['contact_number']?.toString() ?? 'Not provided',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    );
  }
}

class _PropertyCard extends StatelessWidget {
  const _PropertyCard({
    required this.property,
    required this.availabilityUpdating,
    required this.onAvailabilityChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final OwnerProperty property;
  final bool availabilityUpdating;
  final ValueChanged<bool> onAvailabilityChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final imageUrls = property.imageUrls;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 184,
            width: double.infinity,
            child: imageUrls.isEmpty
                ? Container(
                    color: colors.surfaceContainerHigh,
                    child: Icon(
                      Icons.home_work_outlined,
                      size: 54,
                      color: colors.onSurfaceVariant,
                    ),
                  )
                : Image.network(
                    imageUrls.first,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: colors.surfaceContainerHigh,
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (_, _, _) => Container(
                      color: colors.surfaceContainerHigh,
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 48,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _CategoryBadge(label: property.category.label),
                    _StatusBadge(
                      label: property.isVerified
                          ? 'Verified'
                          : 'Pending Verification',
                      positive: property.isVerified,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  property.name,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  '₱${property.monthlyPrice.toStringAsFixed(2)} / month',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: Text(property.address)),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        property.isAvailable ? 'Available' : 'Unavailable',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (availabilityUpdating)
                      const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Switch.adaptive(
                        value: property.isAvailable,
                        onChanged: onAvailabilityChanged,
                      ),
                    IconButton(
                      tooltip: 'Edit property',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete property',
                      onPressed: onDelete,
                      color: colors.error,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSecondaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.positive});

  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = positive
        ? colors.tertiaryContainer
        : colors.errorContainer;
    final foreground = positive
        ? colors.onTertiaryContainer
        : colors.onErrorContainer;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AdminPropertyCategory {
  boardingHouse,
  apartment;

  String get tableName => switch (this) {
    _AdminPropertyCategory.boardingHouse => 'boarding_houses',
    _AdminPropertyCategory.apartment => 'apartments',
  };

  String get label => switch (this) {
    _AdminPropertyCategory.boardingHouse => 'Boarding House',
    _AdminPropertyCategory.apartment => 'Apartment',
  };
}

enum _AdminPropertyFilter { all, pending, verified }

enum _AdminUserType { students, propertyOwners }

class _AdminProperty {
  const _AdminProperty({required this.category, required this.data});

  factory _AdminProperty.fromMap(
    _AdminPropertyCategory category,
    Map<String, dynamic> data,
  ) {
    return _AdminProperty(category: category, data: Map.of(data));
  }

  final _AdminPropertyCategory category;
  final Map<String, dynamic> data;

  String get id => data['id']?.toString() ?? '';
  String get key => '${category.tableName}:$id';
  String get name => data['name']?.toString() ?? 'Untitled property';
  String get address => data['address']?.toString() ?? 'Address not provided';
  String get ownerId => data['owner_id']?.toString() ?? '';
  bool get isVerified => data['is_verified'] == true;
  DateTime? get createdAt =>
      DateTime.tryParse(data['created_at']?.toString() ?? '');
}

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;
  _AdminPropertyFilter _propertyFilter = _AdminPropertyFilter.all;
  _AdminUserType _userType = _AdminUserType.students;
  bool _isLoadingOverview = true;
  bool _isLoadingProperties = false;
  bool _isLoadingUsers = false;
  bool _isLoadingProfile = false;
  String? _overviewError;
  String? _propertyError;
  String? _userError;
  String? _profileError;
  Map<String, int> _metrics = {};
  Map<String, dynamic>? _profile;
  List<_AdminProperty> _properties = [];
  Map<String, Map<String, dynamic>> _ownersById = {};
  List<Map<String, dynamic>> _users = [];
  final Set<String> _updatingProperties = {};
  final Set<String> _deletingProperties = {};
  final Set<String> _updatingUsers = {};
  SupabaseClient get _client => Supabase.instance.client;
  String? get _adminId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  List<_AdminProperty> get _filteredProperties => _properties.where((property) {
    return switch (_propertyFilter) {
      _AdminPropertyFilter.all => true,
      _AdminPropertyFilter.pending => !property.isVerified,
      _AdminPropertyFilter.verified => property.isVerified,
    };
  }).toList();

  Future<void> _loadOverview() async {
    if (mounted) {
      setState(() {
        _isLoadingOverview = true;
        _overviewError = null;
      });
    }
    try {
      final responses = await Future.wait([
        _client.from('students').count(CountOption.exact),
        _client.from('property_owners').count(CountOption.exact),
        _client.from('boarding_houses').count(CountOption.exact),
        _client.from('apartments').count(CountOption.exact),
        _client
            .from('boarding_houses')
            .count(CountOption.exact)
            .eq('is_verified', false),
        _client
            .from('apartments')
            .count(CountOption.exact)
            .eq('is_verified', false),
      ]);
      if (mounted) {
        setState(() {
          _metrics = {
            'Total Students': responses[0],
            'Total Property Owners': responses[1],
            'Total Boarding Houses': responses[2],
            'Total Apartments': responses[3],
            'Pending Verifications': responses[4] + responses[5],
          };
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _overviewError = _readableError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingOverview = false);
      }
    }
  }

  Future<void> _loadProperties() async {
    if (mounted) {
      setState(() {
        _isLoadingProperties = true;
        _propertyError = null;
      });
    }
    try {
      final responses = await Future.wait([
        _client
            .from('boarding_houses')
            .select()
            .order('created_at', ascending: false),
        _client
            .from('apartments')
            .select()
            .order('created_at', ascending: false),
        _client.from('property_owners').select('id,full_name,email'),
      ]);
      final properties = <_AdminProperty>[
        ...(responses[0] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(
              (row) => _AdminProperty.fromMap(
                _AdminPropertyCategory.boardingHouse,
                row,
              ),
            ),
        ...(responses[1] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(
              (row) =>
                  _AdminProperty.fromMap(_AdminPropertyCategory.apartment, row),
            ),
      ];
      properties.sort((a, b) {
        final aDate = a.createdAt;
        final bDate = b.createdAt;
        if (aDate == null) return bDate == null ? 0 : 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
      final owners = <String, Map<String, dynamic>>{};
      for (final owner
          in (responses[2] as List<dynamic>)
              .whereType<Map<String, dynamic>>()) {
        owners[owner['id']?.toString() ?? ''] = owner;
      }
      if (mounted) {
        setState(() {
          _properties = properties;
          _ownersById = owners;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _propertyError = _readableError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingProperties = false);
      }
    }
  }

  Future<void> _loadUsers() async {
    if (mounted) {
      setState(() {
        _isLoadingUsers = true;
        _userError = null;
      });
    }
    try {
      final users = _userType == _AdminUserType.students
          ? await _client
                .from('students')
                .select(
                  'id,full_name,email,student_number,contact_number,is_active',
                )
                .order('full_name')
          : await _client
                .from('property_owners')
                .select('id,full_name,email,contact_number,is_active')
                .order('full_name');
      if (mounted) {
        setState(() {
          _users = users;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _userError = _readableError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingUsers = false);
      }
    }
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _isLoadingProfile = true;
        _profileError = null;
      });
    }
    try {
      final adminId = _adminId;
      if (adminId == null) {
        throw const FormatException(
          'Please sign in again to view your profile.',
        );
      }
      final profile = await _client
          .from('administrators')
          .select()
          .eq('id', adminId)
          .maybeSingle();
      if (profile == null) {
        throw const FormatException(
          'Your administrator profile could not be found.',
        );
      }
      if (mounted) setState(() => _profile = profile);
    } catch (error) {
      if (mounted) {
        setState(() => _profileError = _readableError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  Future<void> _refreshSelectedTab() async {
    switch (_selectedIndex) {
      case 0:
        await _loadOverview();
      case 1:
        await _loadProperties();
      case 2:
        await _loadUsers();
      case 3:
        await _loadProfile();
    }
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        _loadOverview();
      case 1:
        _loadProperties();
      case 2:
        _loadUsers();
      case 3:
        _loadProfile();
    }
  }

  Future<void> _setPropertyVerification(
    _AdminProperty property,
    bool verified,
  ) async {
    final oldValue = property.isVerified;
    setState(() {
      _updatingProperties.add(property.key);
      property.data['is_verified'] = verified;
    });
    try {
      final updated = await _client
          .from(property.category.tableName)
          .update({'is_verified': verified})
          .eq('id', property.id)
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw const FormatException('The listing could not be updated.');
      }
      if (mounted) {
        _showMessage(verified ? 'Property verified.' : 'Verification revoked.');
        await _loadOverview();
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => property.data['is_verified'] = oldValue);
        _showMessage('Could not update verification: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingProperties.remove(property.key));
      }
    }
  }

  Future<void> _deleteProperty(_AdminProperty property) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text(
          '“${property.name}” will be permanently removed from DormRent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    setState(() => _deletingProperties.add(property.key));
    try {
      final deleted = await _client
          .from(property.category.tableName)
          .delete()
          .eq('id', property.id)
          .select('id')
          .maybeSingle();
      if (deleted == null) {
        throw const FormatException('The listing could not be deleted.');
      }
      if (mounted) {
        setState(() {
          _properties.removeWhere((item) => item.key == property.key);
        });
        _showMessage('Property deleted.');
        await _loadOverview();
      }
    } on Exception catch (error) {
      if (mounted) {
        _showMessage('Could not delete property: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _deletingProperties.remove(property.key));
      }
    }
  }

  Future<void> _setUserActive(Map<String, dynamic> user, bool active) async {
    final userId = user['id']?.toString();
    if (userId == null) {
      _showMessage('This user has no valid account ID.');
      return;
    }
    final key = '${_userType.name}:$userId';
    final oldValue = user['is_active'] == true;
    setState(() {
      _updatingUsers.add(key);
      user['is_active'] = active;
    });
    final table = _userType == _AdminUserType.students
        ? 'students'
        : 'property_owners';
    try {
      final updated = await _client
          .from(table)
          .update({'is_active': active})
          .eq('id', userId)
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw const FormatException('The user account could not be updated.');
      }
      if (mounted) {
        _showMessage(active ? 'Account activated.' : 'Account deactivated.');
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => user['is_active'] = oldValue);
        _showMessage('Could not update account status: $error');
      }
    } finally {
      if (mounted) setState(() => _updatingUsers.remove(key));
    }
  }

  Future<void> _signOut() async {
    try {
      await _client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on AuthException catch (error) {
      _showMessage(error.message);
    } on Exception catch (error) {
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _readableError(Object error) {
    if (error is PostgrestException) return error.message;
    if (error is AuthException) return error.message;
    if (error is FormatException) return error.message;
    return error.toString();
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Overview', 'Properties', 'Users', 'Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshSelectedTab,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: switch (_selectedIndex) {
        0 => _buildOverviewTab(),
        1 => _buildPropertiesTab(),
        2 => _buildUsersTab(),
        3 => _buildProfileTab(),
        _ => _buildOverviewTab(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment),
            label: 'Properties',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    const metricTitles = [
      'Total Students',
      'Total Property Owners',
      'Total Boarding Houses',
      'Total Apartments',
      'Pending Verifications',
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isLoadingOverview) const LinearProgressIndicator(),
        if (_overviewError != null) ...[
          Text(_overviewError!),
          ElevatedButton(onPressed: _loadOverview, child: const Text('Retry')),
        ],
        for (final title in metricTitles)
          Card(
            child: ListTile(
              title: Text(title),
              trailing: Text('${_metrics[title] ?? 0}'),
            ),
          ),
        ElevatedButton(
          onPressed: _selectTabToProperties,
          child: const Text('Properties'),
        ),
      ],
    );
  }

  Widget _buildPropertiesTab() {
    final properties = _filteredProperties;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isLoadingProperties) const LinearProgressIndicator(),
        if (_propertyError != null) ...[
          Text(_propertyError!),
          ElevatedButton(
            onPressed: _loadProperties,
            child: const Text('Retry'),
          ),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in _AdminPropertyFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(switch (filter) {
                      _AdminPropertyFilter.all => 'All',
                      _AdminPropertyFilter.pending => 'Pending Verification',
                      _AdminPropertyFilter.verified => 'Verified',
                    }),
                    selected: _propertyFilter == filter,
                    onSelected: (_) => setState(() => _propertyFilter = filter),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (properties.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No properties found.'),
          ),
        for (final property in properties)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(property.address),
                  const SizedBox(height: 4),
                  Text(
                    'Owner: ${_ownersById[property.ownerId]?['full_name'] ?? property.ownerId}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    property.isVerified ? 'Verified' : 'Pending Verification',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: property.isVerified
                            ? FilledButton.tonal(
                                onPressed:
                                    _updatingProperties.contains(property.key)
                                    ? null
                                    : () => _setPropertyVerification(
                                        property,
                                        false,
                                      ),
                                child: const Text('Revoke'),
                              )
                            : FilledButton(
                                onPressed:
                                    _updatingProperties.contains(property.key)
                                    ? null
                                    : () => _setPropertyVerification(
                                        property,
                                        true,
                                      ),
                                child: const Text('Verify'),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _deletingProperties.contains(property.key)
                              ? null
                              : () => _deleteProperty(property),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                          ),
                          child: const Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUsersTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isLoadingUsers) const LinearProgressIndicator(),
        if (_userError != null) ...[
          Text(_userError!),
          ElevatedButton(onPressed: _loadUsers, child: const Text('Retry')),
        ],
        SegmentedButton<_AdminUserType>(
          segments: const [
            ButtonSegment(
              value: _AdminUserType.students,
              label: Text('Students'),
            ),
            ButtonSegment(
              value: _AdminUserType.propertyOwners,
              label: Text('Property Owners'),
            ),
          ],
          selected: {_userType},
          onSelectionChanged: (selected) {
            setState(() => _userType = selected.first);
            _loadUsers();
          },
        ),
        if (_users.isEmpty) const Text('No users found.'),
        for (final user in _users)
          ListTile(
            title: Text(user['full_name']?.toString() ?? 'Unnamed account'),
            subtitle: Text(user['email']?.toString() ?? 'No email'),
            trailing: Switch(
              value: user['is_active'] == true,
              onChanged: (value) => _setUserActive(user, value),
            ),
          ),
      ],
    );
  }

  Widget _buildProfileTab() {
    final user = _client.auth.currentUser;
    final profile = _profile;
    final name =
        profile?['full_name']?.toString() ??
        profile?['name']?.toString() ??
        user?.userMetadata?['full_name']?.toString() ??
        'Administrator';
    final email =
        profile?['email']?.toString() ?? user?.email ?? 'Not provided';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isLoadingProfile) const LinearProgressIndicator(),
        if (_profileError != null) ...[
          Text(_profileError!),
          ElevatedButton(onPressed: _loadProfile, child: const Text('Retry')),
        ],
        ListTile(title: const Text('Name'), subtitle: Text(name)),
        ListTile(title: const Text('Email'), subtitle: Text(email)),
        ElevatedButton(onPressed: _signOut, child: const Text('Sign Out')),
      ],
    );
  }

  void _selectTabToProperties() {
    _selectTab(1);
  }
}
