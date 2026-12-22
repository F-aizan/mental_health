import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/availability_service.dart';

class CounsellorAvailabilityScreen extends StatefulWidget {
  const CounsellorAvailabilityScreen({super.key});

  @override
  State<CounsellorAvailabilityScreen> createState() =>
      _CounsellorAvailabilityScreenState();
}

class _CounsellorAvailabilityScreenState
    extends State<CounsellorAvailabilityScreen> {
  final AvailabilityService _service = AvailabilityService();

  Map<String, dynamic> availability = {};
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadAvailability();
  }

  Future<void> loadAvailability() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return;

    try {
      final result = await _service.getAvailability(uid);

      if (!mounted) return;

      setState(() {
        availability = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showMessage('Unable to load availability: $e', true);
    }
  }

  Future<void> selectTime(String day, String field) async {
    final currentValue = availability[day][field];

    final initialTime = _service.parseTime(currentValue);

    final selected = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (selected == null) return;

    setState(() {
      availability[day][field] = _service.formatTime(selected);
    });
  }

  String displayTime(String value) {
    final time = _service.parseTime(value);
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  Future<void> save() async {
    setState(() => isSaving = true);

    try {
      await _service.saveAvailability(availability);

      if (!mounted) return;

      showMessage('Weekly availability saved successfully!');
    } catch (e) {
      if (!mounted) return;

      showMessage(e.toString().replaceFirst('Exception: ', ''), true);
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  void showMessage(String message, [bool error = false]) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  Widget buildDayCard(String day) {
    final data = availability[day];

    final enabled = data['enabled'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E4F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  day,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF302B43),
                  ),
                ),
              ),
              Switch(
                value: enabled,
                activeThumbColor: const Color(0xFF6558A5),
                onChanged: (value) {
                  setState(() {
                    data['enabled'] = value;
                  });
                },
              ),
            ],
          ),

          if (enabled) ...[
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: timeButton(
                    'Start time',
                    displayTime(data['startTime']),
                    () => selectTime(day, 'startTime'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: timeButton(
                    'End time',
                    displayTime(data['endTime']),
                    () => selectTime(day, 'endTime'),
                  ),
                ),
              ],
            ),
          ] else
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Day unavailable',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget timeButton(String title, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F6FC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: Color(0xFF6558A5),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),
      appBar: AppBar(
        title: const Text('My Availability'),
        backgroundColor: const Color(0xFF6558A5),
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Weekly working hours',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF302B43),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Set the days and times when clients can '
                  'book counselling sessions with you.',
                  style: TextStyle(color: Colors.grey, height: 1.5),
                ),
                const SizedBox(height: 18),

                ...AvailabilityService.weekdays.map((day) => buildDayCard(day)),

                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9F8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF6558A5)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Each appointment lasts 30 minutes. '
                          'Slots are generated continuously '
                          'during your working hours.',
                          style: TextStyle(
                            color: Color(0xFF51457D),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                ElevatedButton(
                  onPressed: isSaving ? null : save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6558A5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Availability',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
    );
  }
}
