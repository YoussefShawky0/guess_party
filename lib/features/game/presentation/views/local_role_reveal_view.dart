import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/exit_role_reveal_dialog.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/pass_phone_card.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_action_button.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_card.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_loading.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_progress.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/flip_card.dart';

/// Shared-Device screen where each player sees their role one by one.
/// before the game starts. This ensures privacy on a shared device.
class LocalRoleRevealScreen extends StatefulWidget {
  final String roomId;
  final Map<String, int>? preservedScores;

  const LocalRoleRevealScreen({
    super.key,
    required this.roomId,
    this.preservedScores,
  });

  @override
  State<LocalRoleRevealScreen> createState() => _LocalRoleRevealScreenState();
}

class _LocalRoleRevealScreenState extends State<LocalRoleRevealScreen>
    with WidgetsBindingObserver {
  int _coverGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || !_isRoleRevealed) return;
    setState(() {
      _isRoleRevealed = false;
      _isRoleScratched = false;
      // Replace the flip and scratch surfaces so no closing animation
      // paints the revealed face while the app is losing focus.
      _coverGeneration++;
    });
  }

  int _currentPlayerIndex = 0;
  bool _isRoleRevealed = false;
  bool _isRoleScratched = false;

  /// The start-game request is in flight; extra taps are ignored.
  bool _isStarting = false;
  List<Player> _players = [];
  String? _roundId;
  String? _imposterPlayerId;
  Character? _character;
  bool _isLoading = true;
  DateTime? _roleRevealStartTime;

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldExit = await showExitRoleRevealDialog(context);

        if (shouldExit == true && context.mounted) {
          context.read<LocalRoleRevealCubit>().clearSecrets();
          _clearSecretFields();
          context.go(AppRoutes.home);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.of(context).background,
        body: BlocConsumer<LocalRoleRevealCubit, LocalRoleRevealState>(
          listener: _onStateChanged,
          builder: (context, state) => _buildForState(context, state, isTablet),
        ),
      ),
    );
  }

  void _onStateChanged(BuildContext context, LocalRoleRevealState state) {
    if (state is LocalRoleRevealLoaded) {
      setState(() {
        _players = state.data.players;
        _roundId = state.data.roundId;
        _imposterPlayerId = state.data.imposterPlayerId;
        _character = state.data.character;
        _isLoading = false;
        _roleRevealStartTime ??= DateTime.now();
      });
    } else if (state is LocalRoleRevealFailure) {
      setState(() {
        _isLoading = false;
        _clearSecretFields();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizedErrorMessage(context.l10n, state.code)),
        ),
      );
    }
  }

  bool get _hasRevealData =>
      !_isLoading &&
      _players.isNotEmpty &&
      _roundId != null &&
      _character != null &&
      _imposterPlayerId != null;

  Widget _buildForState(
    BuildContext context,
    LocalRoleRevealState state,
    bool isTablet,
  ) {
    if (state is LocalRoleRevealFailure) {
      return ErrorScreen(
        message: localizedErrorMessage(context.l10n, state.code),
        // A dropped connection is usually brief: Retry reloads the same
        // round; Go Back really leaves instead of silently retrying.
        onRetry: () => context.read<LocalRoleRevealCubit>().load(widget.roomId),
        onGoBack: () => context.go(AppRoutes.home),
      );
    }
    if (!_hasRevealData) {
      return RoleRevealLoading(isTablet: isTablet);
    }

    final currentPlayer = _players[_currentPlayerIndex];
    final isImposter = _imposterPlayerId == currentPlayer.id;
    final isLastPlayer = _currentPlayerIndex == _players.length - 1;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 48 : 24),
        child: Column(
          children: [
            RoleRevealProgress(
              currentIndex: _currentPlayerIndex,
              total: _players.length,
              isTablet: isTablet,
            ),
            // Pass-the-phone card that turns over to show the role. Keyed by
            // player so the next player's card starts face down instead of
            // turning back (which would flash their role). It keeps a playing
            // card's shape and fits the free space, whatever the text says.
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: isTablet ? 32 : 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isTablet ? 440 : 380),
                    child: AspectRatio(
                      aspectRatio: 5 / 7,
                      child: FlipCard(
                        key: ValueKey((currentPlayer.id, _coverGeneration)),
                        isFlipped: _isRoleRevealed,
                        onTap: _handleAction,
                        front: PassPhoneCard(
                          player: currentPlayer,
                          isTablet: isTablet,
                        ),
                        back: RoleRevealCard(
                          player: currentPlayer,
                          isImposter: isImposter,
                          character: _character!,
                          isTablet: isTablet,
                          onScratched: () =>
                              setState(() => _isRoleScratched = true),
                          isScratched: _isRoleScratched,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            RoleRevealActionButton(
              isRoleRevealed: _isRoleRevealed,
              isLastPlayer: isLastPlayer,
              isTablet: isTablet,
              // After the flip, Next waits until the role was scratched;
              // Start waits for the request already in flight.
              onPressed: _isStarting || (_isRoleRevealed && !_isRoleScratched)
                  ? null
                  : _handleAction,
            ),
            SizedBox(height: isTablet ? 32 : 24),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAction() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_isStarting ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    if (!_isRoleRevealed) {
      // Reveal the role
      setState(() {
        _isRoleRevealed = true;
      });
    } else {
      // Move to next player or start game
      if (_currentPlayerIndex < _players.length - 1) {
        setState(() {
          _currentPlayerIndex++;
          _isRoleRevealed = false;
          _isRoleScratched = false;
        });
      } else {
        // All players have seen their roles, start the game
        // Calculate elapsed time and adjust timer
        if (_isStarting) return;
        if (_roleRevealStartTime != null && _roundId != null) {
          final elapsedSeconds = DateTime.now()
              .difference(_roleRevealStartTime!)
              .inSeconds;

          setState(() => _isStarting = true);
          final extended = await context
              .read<LocalRoleRevealCubit>()
              .extendReveal(roundId: _roundId!, seconds: elapsedSeconds);
          if (!mounted) return;
          if (!extended) {
            setState(() => _isStarting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.couldNotStartSafely)),
            );
            return;
          }
        }

        if (!mounted) return;
        context.read<LocalRoleRevealCubit>().clearSecrets();
        setState(_clearSecretFields);

        context.go(
          AppRoutes.roomLocalGame(widget.roomId),
          extra:
              widget.preservedScores != null &&
                  widget.preservedScores!.isNotEmpty
              ? {'playerScores': widget.preservedScores!}
              : null,
        );
      }
    }
  }

  void _clearSecretFields() {
    _roundId = null;
    _imposterPlayerId = null;
    _character = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clearSecretFields();
    super.dispose();
  }
}
