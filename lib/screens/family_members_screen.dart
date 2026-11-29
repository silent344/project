import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/family_controller.dart';
import '../widgets/app_background.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/family_scope.dart';
import '../widgets/member_list_item.dart';
import 'add_member_screen.dart';
import 'member_details_screen.dart';
import '../widgets/animations/fade_slide_animation.dart';

class FamilyMembersScreen extends StatefulWidget {
  const FamilyMembersScreen({super.key});

  @override
  State<FamilyMembersScreen> createState() => _FamilyMembersScreenState();
}

class _FamilyMembersScreenState extends State<FamilyMembersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToDetails(BuildContext context, String memberId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MemberDetailsScreen(memberId: memberId),
      ),
    );
  }

  void _navigateToAdd(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddMemberScreen(),
      ),
    );
  }

  void _showSortFilterModal(BuildContext context, FamilyController controller) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final relations = controller.existingRelations;

            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Sort & Filter',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            controller.clearFilters();
                            _searchController.clear();
                            Navigator.pop(ctx);
                          },
                          child: const Text('Reset', style: TextStyle(color: Color(0xFFFF6B6B))),
                        ),
                      ],
                    ),
                    Divider(color: const Color(0xFF1E2238).withValues(alpha: 0.08)),
                    const SizedBox(height: 8),
                    const Text('Sort By', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E2238))),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SortOption.values.map((option) {
                        final isSelected = controller.sortOption == option;
                        return ChoiceChip(
                          label: Text(option.label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : const Color(0xFF1E2238))),
                          selected: isSelected,
                          selectedColor: const Color(0xFFFF6B6B),
                          backgroundColor: const Color(0xFFF3F4F6),
                          side: BorderSide(color: isSelected ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                          onSelected: (selected) {
                            if (selected) {
                              controller.setSortOption(option);
                              setModalState(() {});
                            }
                          },
                        );
                      }).toList(),
                    ),
                    if (relations.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Filter by Relation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E2238))),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('All Relations', style: TextStyle(fontSize: 12, color: controller.selectedRelationFilter == null ? Colors.white : const Color(0xFF1E2238))),
                            selected: controller.selectedRelationFilter == null,
                            selectedColor: const Color(0xFFFF6B6B),
                            backgroundColor: const Color(0xFFF3F4F6),
                            side: BorderSide(color: controller.selectedRelationFilter == null ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                            onSelected: (selected) {
                              if (selected) {
                                controller.setRelationFilter(null);
                                setModalState(() {});
                              }
                            },
                          ),
                          ...relations.map((rel) {
                            final isSelected = controller.selectedRelationFilter == rel;
                            return ChoiceChip(
                              label: Text(rel, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : const Color(0xFF1E2238))),
                              selected: isSelected,
                              selectedColor: const Color(0xFFFF6B6B),
                              backgroundColor: const Color(0xFFF3F4F6),
                              side: BorderSide(color: isSelected ? const Color(0xFFFF6B6B) : const Color(0xFFE5E7EB)),
                              onSelected: (selected) {
                                controller.setRelationFilter(selected ? rel : null);
                                setModalState(() {});
                              },
                            );
                          }),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final filteredMembers = controller.filteredMembers;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          title: const Text(
            'Family Members',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          centerTitle: false,
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Column(
          children: [
            // Search and Filter Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Color(0xFF1E2238)),
                        decoration: InputDecoration(
                          hintText: 'Search members...',
                          hintStyle: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFFFF6B6B),
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16, color: Color(0xFF6B7280)),
                                  onPressed: () {
                                    _searchController.clear();
                                    controller.setSearchQuery('');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onChanged: (val) => controller.setSearchQuery(val),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.15)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E2238).withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: Color(0xFFFF6B6B),
                        size: 20,
                      ),
                      onPressed: () => _showSortFilterModal(context, controller),
                    ),
                  ),
                ],
              ),
            ),

            // Members List
            Expanded(
              child: filteredMembers.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.people_outline_rounded,
                              size: 48,
                              color: Color(0xFFFF6B6B),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No members found',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E2238),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'Try another search keyword'
                                  : 'Tap + Add Member to get started',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 90),
                      itemCount: filteredMembers.length,
                      itemBuilder: (context, index) {
                        final member = filteredMembers[index];
                        return FadeSlideAnimation(
                          delay: Duration(milliseconds: 50 * index),
                          child: MemberListItem(
                            member: member,
                            onTap: () => _navigateToDetails(context, member.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton.extended(
          onPressed: () => _navigateToAdd(context),
          backgroundColor: const Color(0xFFFF6B6B),
          foregroundColor: Colors.white,
          elevation: 4,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'Add Member',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: 0,
        onTabSelected: (index) {
          Navigator.of(context).pop();
        },
        onAddPressed: () => _navigateToAdd(context),
      ),
    ),
  );
}
}
