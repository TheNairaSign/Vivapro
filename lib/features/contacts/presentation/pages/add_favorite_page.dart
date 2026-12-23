import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Provider;
import 'package:isar/isar.dart';
import 'package:provider/provider.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/services/important_dates_service.dart';
import 'package:vivapro/features/contacts/data/add_favorites_provider.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/frequency_container.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/important_dates_section.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/profile_details_section.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/profile_uploader_section.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/tag_section.dart';
import 'package:vivapro/components/show_flushbar_custom.dart';

enum FavoriteScrollSection { frequency, priority, dates }

class AddFavoritePage extends ConsumerStatefulWidget {
  const AddFavoritePage({
    super.key, 
    required this.contact, 
    this.favoriteContact,
    this.initialScrollSection,
  });
  final Contact contact;
  final FavoriteContact? favoriteContact;
  final FavoriteScrollSection? initialScrollSection;

  @override
  ConsumerState<AddFavoritePage> createState() => _AddFavoritePageState();
}

class _AddFavoritePageState extends ConsumerState<AddFavoritePage> {
  bool isLoading = false;
  bool isAlreadyFavorite = false;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _scrollController = ScrollController();
  final _frequencyKey = GlobalKey();
  final _priorityKey = GlobalKey();
  final _datesKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyFavorite();
    _nameController.text = widget.contact.displayName ?? '';
    if (widget.contact.phones.isNotEmpty) {
      _phoneController.text = widget.contact.phones.first.number;
    }

    // Initialize provider with existing values if updating
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final favoritesProvider = context.read<AddFavoritesProvider>();
        if (widget.favoriteContact != null) {
          favoritesProvider.initialize(
            frequency: widget.favoriteContact!.callFrequency,
            priority: widget.favoriteContact!.priority,
            photoUrl: widget.favoriteContact!.profilePhotoUrl,
            checkupWeekdays: widget.favoriteContact!.checkupWeekdays,
            checkupMonthDays: widget.favoriteContact!.checkupMonthDays,
            createdAt: widget.favoriteContact!.createdAt,
            tag: widget.favoriteContact!.tag,
            importantDates: widget.favoriteContact!.importantDates,
          );
        } else {
          favoritesProvider.initialize(); // Reset to defaults for new favorites
        }

        _suggestDates(favoritesProvider);

        // Handle initial scroll
        if (widget.initialScrollSection != null) {
          _scrollToSection(widget.initialScrollSection!);
        }
      }
    });
  }

  void _scrollToSection(FavoriteScrollSection section) {
    final key = switch (section) {
      FavoriteScrollSection.frequency => _frequencyKey,
      FavoriteScrollSection.priority => _priorityKey,
      FavoriteScrollSection.dates => _datesKey,
    };
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Fills in a birthday already saved in the phone's contacts.
  Future<void> _suggestDates(AddFavoritesProvider provider) async {
    final id = widget.contact.id;
    if (id == null || provider.importantDates != null) return;
    final dates = await readContactDates(id);
    if (mounted && dates != null) provider.suggestImportantDates(dates);
  }

  Future<void> _checkIfAlreadyFavorite() async {
    if (widget.contact.id == null) return;
    final isFavorite = await ref.read(favoriteCacheServiceProvider).isFavorite(widget.contact.id!);
    if (mounted) {
      setState(() => isAlreadyFavorite = isFavorite);
    }
  }

  Future<void> submitContact() async {
    if (isLoading) return;

    if (_nameController.text.isEmpty || _phoneController.text.isEmpty) {
      showFlushbarCustom(context, 'Missing Info', 'Please fill in all fields');
      return;
    }

    final favoritesProvider = context.read<AddFavoritesProvider>();

    if (favoritesProvider.callFrequency == CallFrequency.custom &&
        favoritesProvider.checkupWeekdays.isEmpty &&
        favoritesProvider.checkupMonthDays.isEmpty) {
      showFlushbarCustom(context, 'Missing Info', 'Select at least one day or date for custom checkups');
      return;
    }

    setState(() => isLoading = true);

    try {
      if (widget.contact.id == null) {
        showFlushbarCustom(context, 'Error', 'Failed to save contact: Contact ID is null');
        return;
      }
      await ref.read(favoriteCacheServiceProvider).addFavorite(
        FavoriteContact.create(
          isarId: widget.favoriteContact?.isarId ?? Isar.autoIncrement,
          id: widget.contact.id!,
          callFrequency: favoritesProvider.callFrequency,
          contactDetails: widget.contact,
          priority: favoritesProvider.callPriority,
          // Not editable here: carry over so saving an edit doesn't reset them.
          inAppUserId: widget.favoriteContact?.inAppUserId,
          lastInteractionAt: widget.favoriteContact?.lastInteractionAt,
          createdAt: widget.favoriteContact?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
          profilePhotoUrl: favoritesProvider.profilePhotoUrl,
          checkupWeekdays: favoritesProvider.checkupWeekdays,
          checkupMonthDays: favoritesProvider.checkupMonthDays,
          tag: favoritesProvider.tag,
          importantDates: favoritesProvider.importantDates,
        ),
      );

      if (mounted) {
        Navigator.pop(context);
        showFlushbarCustom(context, 'Success', widget.favoriteContact != null ? 'Contact updated successfully' : 'Contact saved successfully');
      }
    } catch (e) {
      if (mounted) {
        showFlushbarCustom(context, 'Error', 'Failed to save contact: $e');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leadingWidth: 80,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(
          widget.favoriteContact != null ? 'Update Favorite' : 'Add Favorite',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: isDark ? Colors.white : const Color(0xFF101828),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          if (isAlreadyFavorite)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.orange.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'This contact is already in your favorites.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.orange[800],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              child: Column(
                children: [
                  ProfileUploaderSection(),
                  const SizedBox(height: 35),
                  ProfileDetailsSection(nameController: _nameController, phoneController: _phoneController),
                  const SizedBox(height: 25),
                  const TagSection(),
                  const SizedBox(height: 25),
                  ImportantDatesSection(key: _datesKey),
                  const SizedBox(height: 25),
                  FrequencyContainer(
                    frequencyKey: _frequencyKey,
                    priorityKey: _priorityKey,
                  ),
                  const SizedBox(height: 30),
                  _buildSaveButton(primaryColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(Color primaryColor) {
    final bool canSave = !isLoading; // Allow saving if updating or new
    
    return Container(
      width: double.infinity,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: canSave ? primaryColor : Colors.grey[300],
      ),
      child: ElevatedButton(
        onPressed: canSave ? submitContact : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.favoriteContact != null ? 'Update Favorite' : 'Save to Favorites',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded, size: 18),
                  ),
                ],
              ),
      ),
    );
  }
 
}
