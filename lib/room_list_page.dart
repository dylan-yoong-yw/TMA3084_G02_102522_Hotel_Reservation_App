import 'package:flutter/material.dart';

import 'room_type.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({
    super.key,
    required this.preferred,
    required this.guests,
    required this.checkIn,
  });

  final RoomPreference preferred;
  final int guests;
  final String checkIn;

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  late final List<RoomType> _rooms;

  @override
  void initState() {
    super.initState();
    _rooms = buildRooms(widget.preferred);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final guestText =
        '${widget.guests} ${widget.guests == 1 ? 'guest' : 'guests'}';

    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Room')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Visual change: stay summary card with icons
            Card(
              color: scheme.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.event_available, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Check-in ${widget.checkIn}',
                      style: textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Icon(Icons.people_outline, color: scheme.primary),
                    const SizedBox(width: 4),
                    Text(guestText, style: textTheme.titleMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ExpansionPanelList(
                expansionCallback: (int index, bool isExpanded) {
                  setState(() => _rooms[index].isExpanded = isExpanded);
                },
                children: _rooms.map<ExpansionPanel>((RoomType room) {
                  return ExpansionPanel(
                    isExpanded: room.isExpanded,
                    canTapOnHeader: true,
                    headerBuilder: (BuildContext context, bool isExpanded) {
                      // Visual change: icon badge and price on each header
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: scheme.secondaryContainer,
                          child: Icon(room.icon, color: scheme.secondary),
                        ),
                        title: Text(
                          room.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'From RM ${nightlyRate(room.preference)}',
                        ),
                      );
                    },
                    body: ListTile(title: Text(room.description)),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
