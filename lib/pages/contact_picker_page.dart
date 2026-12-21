import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart' hide Contact;
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:vivapro/core/utils/search_contacts.dart';
import 'package:vivapro/widgets/custom_back_button.dart';
import 'package:vivapro/widgets/custom_text_field.dart';

class ContactPickerPage extends StatefulWidget {
  const ContactPickerPage({super.key});

  @override
  State<ContactPickerPage> createState() => _ContactPickerPageState();
}

class _ContactPickerPageState extends State<ContactPickerPage> {
  List<Contact>? _contacts;
  bool _permissionDenied = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchContacts() async {
    final permission = await FlutterContacts.permissions.request(.readWrite);
    if (permission != PermissionStatus.granted) {
      if (mounted) setState(() => _permissionDenied = true);
    } else {
      final contacts = await FlutterContacts.getAll(properties: {ContactProperty.name, ContactProperty.phone});
      if (mounted) {
        setState(() {
          _contacts = contacts;
          _permissionDenied = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
         leading: CustomBackButton(),
        title: Text(
          'Select a Contact',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_permissionDenied) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Permission denied'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _fetchContacts,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_contacts == null) {
      return Center(
        child: LoadingAnimationWidget.threeRotatingDots(
          color: Theme.of(context).colorScheme.primary,
          size: 30,
        ),
      );
    }

    if (_contacts!.isEmpty) {
      return const Center(child: Text('No contacts found'));
    }

    return Column(
      children: [
        _searchField(),
        Expanded(
          // Rebuilds only the results as the user types.
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) => _results(value.text),
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: CustomTextfield(
        controller: _searchController,
        hintText: 'Search by name or number',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _searchController.clear,
                ),
        ),
      ),
    );
  }

  Widget _results(String query) {
    final contacts = searchContacts(_contacts!, query);

    if (contacts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('No contacts match "${query.trim()}"', textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 40),
      itemCount: contacts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final contact = contacts[i];
        final numbers = contact.phones.map((p) => p.number).where((n) => n.isNotEmpty);
        final hasPhoto = contact.photo != null && contact.photo!.thumbnail != null;
        
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              backgroundImage: hasPhoto ? MemoryImage(contact.photo!.thumbnail!) : null,
              child: !hasPhoto
                  ? Text(
                      ((contact.displayName ?? 'John Doe').isNotEmpty)
                          ? (contact.displayName ?? 'John Doe').characters.first.toUpperCase()
                          : '?',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            title: Text(contact.displayName ?? 'John Doe'),
            subtitle: numbers.isNotEmpty ? Text(numbers.first) : null,
            onTap: () {
              Navigator.of(context).pop(contact);
            },
          ),
        );
      },
    );
  }
}
