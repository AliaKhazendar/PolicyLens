import '../../core/theme/design.dart';

class PolicyLensBottomNavigation extends StatelessWidget {
  const PolicyLensBottomNavigation({
    super.key,
    required this.index,
    required this.onSelected,
  });
  final int index;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: index,
    onDestinationSelected: onSelected,
    backgroundColor: Colors.white,
    indicatorColor: LensColors.pale,
    height: 70,
    destinations: [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home, color: LensColors.blue),
        label: context.l('Home', 'الرئيسية'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.search),
        selectedIcon: const Icon(Icons.manage_search, color: LensColors.blue),
        label: context.l('Explore', 'استكشاف'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.bookmark_outline),
        selectedIcon: const Icon(Icons.bookmark, color: LensColors.blue),
        label: context.l('My Analyses', 'تحليلاتي'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        selectedIcon: const Icon(Icons.person, color: LensColors.blue),
        label: context.l('Profile', 'الملف'),
      ),
    ],
  );
}
