import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/auth_models.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/screens/auth/sign_in_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/suitability_service.dart';
import 'package:veriqo_app/theme/app_colors.dart';

/// User profile and aspect priority settings screen.
/// Allows adjusting aspect priority weights for each category,
/// editing profile details with validation, and reviewing past comparisons.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ProductCategory _activePrefCategory = ProductCategory.smartphones;

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final user = appState.userProfile;
    final weights = appState.weightsFor(_activePrefCategory);
    final normalized = SuitabilityService.normalizeWeights(
      _activePrefCategory,
      weights,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Preferences')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Session Status Badge
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: appState.isAuthenticated
                  ? AppColors.positiveBg
                  : AppColors.softLavender,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: appState.isAuthenticated
                    ? AppColors.tealPrimary.withValues(alpha: 0.35)
                    : AppColors.lavenderBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  appState.isAuthenticated
                      ? Icons.verified_user_outlined
                      : Icons.offline_bolt_outlined,
                  size: 16,
                  color: appState.isAuthenticated
                      ? AppColors.tealDark
                      : AppColors.deepNavy,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appState.isAuthenticated
                        ? 'Authenticated Session (JWT Active)'
                        : 'Offline Demo Mode (Local Prototype)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: appState.isAuthenticated
                          ? AppColors.tealDark
                          : AppColors.deepNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // User Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.softLavender,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name.substring(0, 1).toUpperCase()
                              : 'V',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepNavy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepNavy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (user.phone.isNotEmpty)
                              Text(
                                user.phone,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        tooltip: 'Edit Profile',
                        onPressed: () =>
                            _showEditProfileDialog(context, appState, user),
                      ),
                    ],
                  ),
                  if (user.address.isNotEmpty) ...[
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            user.address,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Aspect Priority Weights (Research Engine Control)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.tune_rounded,
                        size: 20,
                        color: AppColors.tealDark,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Aspect Importance Priorities',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Set how heavily each product aspect influences your personalised suitability scores. Weights are auto-normalised.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),

                  // Category Selector for Preferences
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: ProductCategory.values.map((cat) {
                        final isSelected = cat == _activePrefCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            avatar: Icon(cat.icon, size: 14),
                            label: Text(cat.shortLabel),
                            selected: isSelected,
                            onSelected: (val) {
                              if (val) {
                                setState(() => _activePrefCategory = cat);
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Sliders for canonical aspects of the category
                  ..._activePrefCategory.aspectDefinitions.map((def) {
                    final currentVal = weights[def.key] ?? 10.0;
                    final normPct = ((normalized[def.key] ?? 0.0) * 100)
                        .round();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                def.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '$normPct% weight (${currentVal.round()} pts)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.tealDark,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: currentVal,
                            min: 0,
                            max: 100,
                            divisions: 20,
                            activeColor: AppColors.tealPrimary,
                            inactiveColor: AppColors.borderLight,
                            onChanged: (newVal) {
                              appState.updateAspectWeight(
                                _activePrefCategory,
                                def.key,
                                newVal,
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Shortcuts & Demo Sections
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.bookmark_outline_rounded,
                    color: AppColors.tealDark,
                  ),
                  title: const Text(
                    'Saved Products (Wishlist)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${appState.savedIds.length} items saved'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => appState.setTabIndex(3),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.compare_arrows_rounded,
                    color: AppColors.tealDark,
                  ),
                  title: const Text(
                    'Comparison History',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${appState.comparisonHistory.length} saved sessions',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => appState.setTabIndex(2),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.textMuted,
                  ),
                  title: const Text(
                    'Order History',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'No orders (Research Prototype • Payments Disabled)',
                  ),
                  trailing: const Icon(Icons.info_outline_rounded, size: 18),
                  onTap: () => _showOrderNotice(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Logout Action
          OutlinedButton.icon(
            onPressed: () => _showLogoutConfirm(context, appState),
            icon: const Icon(Icons.logout_rounded, color: AppColors.negative),
            label: Text(
              appState.isAuthenticated ? 'Log Out' : 'Exit Demo / Sign In',
              style: const TextStyle(color: AppColors.negative),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: AppColors.negative.withValues(alpha: 0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(
    BuildContext context,
    AppState appState,
    UserProfile user,
  ) {
    final nameCtrl = TextEditingController(text: user.name);
    final emailCtrl = TextEditingController(text: user.email);
    final phoneCtrl = TextEditingController(text: user.phone);
    final addressCtrl = TextEditingController(text: user.address);
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    enabled: !appState.isAuthenticated,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      helperText: appState.isAuthenticated
                          ? 'Account email cannot be changed here'
                          : null,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      if (val == null || !val.contains('@')) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Contact Number',
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Address'),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                try {
                  await appState.updateProfile(
                    UserProfile(
                      name: nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      address: addressCtrl.text.trim(),
                    ),
                  );
                  if (!dialogCtx.mounted) return;
                  Navigator.of(dialogCtx).pop();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile updated successfully!'),
                    ),
                  );
                } on ApiException catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.message),
                      backgroundColor: AppColors.negative,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showOrderNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Order History Notice'),
        content: const Text(
          'Veriqo is an academic research application focused on Aspect-Based Sentiment Analysis and personalised shopping decision support. Payment gateways, order processing, and checkout are intentionally disabled.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirm(BuildContext context, AppState appState) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appState.isAuthenticated ? 'Log Out' : 'Exit Demo Mode'),
        content: Text(
          appState.isAuthenticated
              ? 'This will clear your saved authentication token and return you to the Sign In screen.'
              : 'Return to the Sign In screen to sign in with an account or re-enter Demo Mode.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await appState.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
                (_) => false,
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}
