import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindcare_mentalwellness/services/encryption_service.dart';
import 'services/google_auth_service.dart';

const Color signupPurple = Color(0xFF6558A5);
const Color signupLavender = Color(0xFF9285C9);
const Color signupBackground = Color(0xFFF7F6FC);

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  DateTime? _dob;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  String _role = 'Client';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  int _ageAt(DateTime dob) {
    final today = DateTime.now();
    var age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _chooseDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      helpText: 'Select your date of birth',
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _initializeEncryptionSafely() async {
    try {
      await EncryptionService.initialize();

      final encryptionService = EncryptionService();

      await encryptionService.ensureIdentityRegistered();

      await encryptionService.generateAndPublishPreKeys();

      debugPrint('MindCare encryption initialized successfully.');
    } catch (e, stackTrace) {
      // Do not undo a successful Firebase login because
      // encryption setup failed.
      debugPrint('Encryption initialization failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  //Google Signup
  Future<void> _googleSignup() async {
    //check for dob
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your date of birth.')),
      );
      return;
    }

    final age = _ageAt(_dob!);
    if (age < 13) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Registration is currently available for users aged 13 and above.',
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      await GoogleAuthService.signInWithGoogleForSignup(
        role: _role,
        dob: _dob!,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      unawaited(_initializeEncryptionSafely());
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Google registration failed.')),
      );
    } catch (e) {
      debugPrint('Google signup error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not register with Google. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your date of birth.')),
      );
      return;
    }
    final age = _ageAt(_dob!);
    if (age < 13) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Registration is currently available for users aged 13 and above.',
          ),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _email.text.trim(),
            password: _password.text,
          );
      final user = credential.user;
      if (user == null) throw FirebaseAuthException(code: 'user-not-found');
      await user.updateDisplayName(_name.text.trim());
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'uid': user.uid,
        'Name': _name.text.trim(),
        'Email': _email.text.trim(),
        'Role': _role,
        'DOB': Timestamp.fromDate(DateTime(_dob!.year, _dob!.month, _dob!.day)),
        'CreatedAt': FieldValue.serverTimestamp(),
        'ApprovalStatus': _role == 'Counsellor' ? 'Pending' : 'Approved',
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      unawaited(_initializeEncryptionSafely());
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'An account already exists for this email.';
          break;

        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;

        default:
          message = e.message ?? 'Registration failed. Please try again.';
          break;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not complete registration. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: signupPurple),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: signupPurple, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: signupBackground,
      appBar: AppBar(
        title: const Text('Create account'),
        backgroundColor: signupPurple,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.spa_rounded, color: signupPurple, size: 48),
                  const SizedBox(height: 10),
                  const Text(
                    'Start your wellness journey',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: signupPurple,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _name,
                    decoration: _decoration('Full name', Icons.person_outline),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter your name'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration(
                      'Email address',
                      Icons.email_outlined,
                    ),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  InkWell(
                    onTap: _chooseDob,

                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: _decoration(
                        'Date of birth',
                        Icons.cake_outlined,
                      ),
                      child: Text(
                        _dob == null
                            ? 'Choose date of birth'
                            : '${_dob!.day.toString().padLeft(2, '0')}/${_dob!.month.toString().padLeft(2, '0')}/${_dob!.year}',
                        style: TextStyle(
                          color: _dob == null ? Colors.black54 : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 7, left: 4),
                    child: Text(
                      'You must be at least 13 years old to create an account.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    decoration: _decoration('Password', Icons.lock_outline)
                        .copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _hidePassword = !_hidePassword),
                          ),
                        ),
                    validator: (v) => v == null || v.length < 6
                        ? 'Password must be at least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: _hideConfirm,
                    decoration:
                        _decoration(
                          'Confirm password',
                          Icons.lock_reset,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _hideConfirm
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _hideConfirm = !_hideConfirm),
                          ),
                        ),
                    validator: (v) =>
                        v != _password.text ? 'Passwords do not match' : null,
                  ),
                  const SizedBox(height: 13),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: _decoration(
                      'Account type',
                      Icons.badge_outlined,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    dropdownColor: Colors.white,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: signupPurple,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'Client',
                        child: Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              color: signupPurple,
                            ),
                            SizedBox(width: 12),
                            Text('Client'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'Counsellor',
                        child: Row(
                          children: [
                            Icon(
                              Icons.medical_services_outlined,
                              color: signupPurple,
                            ),
                            SizedBox(width: 12),
                            Text('Counsellor'),
                          ],
                        ),
                      ),
                    ],
                    onChanged: _loading
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _role = value;
                              });
                            }
                          },
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _loading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: signupPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Create account',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 20),

                  const Center(
                    child: Text('OR', style: TextStyle(color: Colors.black54)),
                  ),

                  const SizedBox(height: 20),

                  OutlinedButton.icon(
                    onPressed: _loading ? null : _googleSignup,
                    icon: const Icon(
                      Icons.g_mobiledata,
                      size: 32,
                      color: signupPurple,
                    ),
                    label: const Text(
                      'Sign up with Google',
                      style: TextStyle(
                        color: signupPurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: signupPurple),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Center(
                    child: Text(
                      'Please Select DOB and confirm Account Type for Google Signup',
                      style: TextStyle(color: Colors.black54),
                    ),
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
