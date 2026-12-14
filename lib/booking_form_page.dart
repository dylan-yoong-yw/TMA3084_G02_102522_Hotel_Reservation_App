import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'ai_screen.dart';
import 'ai_service.dart';
import 'auth_page.dart';
import 'firebase_ai_service.dart';
import 'hotel_map_page.dart';
import 'hotel_repository.dart';
import 'location_service.dart';
import 'map_config.dart';
import 'reservation_repository.dart';
import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({
    super.key,
    this.auth,
    this.reservations,
    this.aiService,
    this.hotels,
    this.location,
  });

  /// The signed-in FirebaseAuth. Tests can leave it null.
  final FirebaseAuth? auth;

  /// Saves bookings to Firestore. When null (older tests), nothing is saved.
  final ReservationRepository? reservations;

  /// The AI used by Ask AI. When null, the app uses Gemini.
  final AiService? aiService;

  /// Hotels and GPS for the map. When null, the app uses Firestore and
  /// the real GPS. Tests pass fakes.
  final HotelRepository? hotels;
  final LocationService? location;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  String? _dateError;
  String? _policyError;
  bool _saving = false;

  static const _fieldRadius = BorderRadius.all(Radius.circular(12));

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final auth = widget.auth ?? FirebaseAuth.instance;
    await auth.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AuthPage(auth: widget.auth, reservations: widget.reservations),
      ),
    );
  }

  void _openMap() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => HotelMapPage(
          hotels: widget.hotels ?? HotelRepository(),
          location: widget.location ?? GeolocatorLocationService(),
          tileKey: mapTilerKey,
        ),
      ),
    );
  }

  void _openAi() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AiScreen(service: widget.aiService ?? FirebaseAiService()),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  int get _total =>
      nightlyRate(_room) +
      (_breakfast ? breakfastRatePerGuest * _guests.round() : 0);

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);
    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });
    if (!formIsValid || dateError != null || policyError != null) return;

    final guest = _nameController.text.trim();
    final checkIn = _checkIn!;

    final reservations = widget.reservations;
    if (reservations != null) {
      setState(() => _saving = true);
      try {
        final user = widget.auth?.currentUser;
        await reservations.addReservation(
          uid: user?.uid ?? '',
          email: user?.email ?? '',
          guestName: guest,
          phone: _phoneController.text.trim(),
          checkIn: checkIn,
          guests: _guests.round(),
          room: _room,
          breakfast: _breakfast,
          pricePerNight: _total,
        );
      } on FirebaseException {
        _saveFailed();
        return;
      } catch (_) {
        _saveFailed();
        return;
      }
      if (!mounted) return;
      setState(() => _saving = false);
    }

    final checkInText = MaterialLocalizations.of(context)
        .formatShortDate(checkIn);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Booking saved for $guest')));
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          preferred: _room,
          guests: _guests.round(),
          checkIn: checkInText,
        ),
      ),
    );
  }

  void _saveFailed() {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not save your booking. Try again.')),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Animations 2 and 3: the card colour follows the room type
  // (AnimatedContainer) and the price pops in when it changes
  // (AnimatedSwitcher with ScaleTransition).
  Widget _priceCard() {
    final scheme = Theme.of(context).colorScheme;
    final total = _total;
    final cardColor = switch (_room) {
      RoomPreference.single => scheme.secondaryContainer,
      RoomPreference.double => scheme.primaryContainer,
      RoomPreference.family => scheme.tertiaryContainer,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined),
          const SizedBox(width: 12),
          const Expanded(child: Text('Estimated price per night')),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (Widget child, Animation<double> animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Text(
              'RM $total',
              key: ValueKey<int>(total),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = _checkIn;
    final dateError = _dateError;
    final policyError = _policyError;
    final errorStyle = TextStyle(
      color: Theme.of(context).colorScheme.error,
      fontSize: 12,
    );
    final email = widget.auth?.currentUser?.email;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Room'),
        actions: [
          IconButton(
            tooltip: 'Hotel map',
            icon: const Icon(Icons.map_outlined),
            onPressed: _openMap,
          ),
          IconButton(
            tooltip: 'Ask AI',
            icon: const Icon(Icons.auto_awesome),
            onPressed: _openAi,
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _WelcomeBanner(),
              if (email != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Signed in as $email',
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              _sectionTitle('Your details'),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Guest name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(borderRadius: _fieldRadius),
                ),
                validator: validateName,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(borderRadius: _fieldRadius),
                ),
                validator: validatePhone,
              ),
              const SizedBox(height: 16),
              _sectionTitle('Your stay'),
              OutlinedButton.icon(
                onPressed: _pickDate,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: _fieldRadius,
                  ),
                ),
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  checkIn == null
                      ? 'Choose check-in date'
                      : MaterialLocalizations.of(context)
                            .formatShortDate(checkIn),
                ),
              ),
              if (dateError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(dateError, style: errorStyle),
                ),
              const SizedBox(height: 16),
              Text('Guests: ${_guests.round()}'),
              Slider(
                value: _guests,
                min: 1,
                max: 6,
                divisions: 5,
                label: _guests.round().toString(),
                onChanged: (double value) => setState(() => _guests = value),
              ),
              const SizedBox(height: 8),
              SegmentedButton<RoomPreference>(
                segments: const [
                  ButtonSegment(
                    value: RoomPreference.single,
                    label: Text('Single'),
                    icon: Icon(Icons.single_bed),
                  ),
                  ButtonSegment(
                    value: RoomPreference.double,
                    label: Text('Double'),
                    icon: Icon(Icons.bed),
                  ),
                  ButtonSegment(
                    value: RoomPreference.family,
                    label: Text('Family'),
                    icon: Icon(Icons.family_restroom),
                  ),
                ],
                selected: {_room},
                onSelectionChanged: (Set<RoomPreference> next) =>
                    setState(() => _room = next.first),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Include breakfast'),
                subtitle: const Text('RM $breakfastRatePerGuest per guest'),
                value: _breakfast,
                onChanged: (bool value) => setState(() => _breakfast = value),
              ),
              const SizedBox(height: 8),
              _priceCard(),
              const SizedBox(height: 8),
              CheckboxListTile(
                title: const Text('I accept the hotel policy'),
                value: _accepted,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (bool? value) {
                  setState(() {
                    _accepted = value ?? false;
                    _policyError = null;
                  });
                },
              ),
              if (policyError != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(policyError, style: errorStyle),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: _fieldRadius,
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Reserve'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Animation 1: the banner fades in and slides up when the screen opens
// (TweenAnimationBuilder).
class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [scheme.primary, scheme.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(Icons.hotel, size: 44, color: scheme.onPrimary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Riverside Stay Kuching',
                    style: textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Book your room in under a minute',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.9),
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
}
