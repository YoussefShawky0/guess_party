import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/join_room_header.dart';
import 'widgets/join_room_invites.dart';
import 'widgets/room_code_input.dart';

class JoinRoomView extends StatefulWidget {
  const JoinRoomView({super.key, required this.session});

  final AuthSessionService session;

  @override
  State<JoinRoomView> createState() => _JoinRoomViewState();
}

class _JoinRoomViewState extends State<JoinRoomView> {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  String? _lastAttempt;
  bool _notFound = false;
  bool _acceptingInvite = false;

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _codeChanged(String value) {
    if (value == _lastAttempt) return;
    setState(() {
      _lastAttempt = null;
      _notFound = false;
    });
    _joinRoom();
  }

  void _joinRoom() {
    final cubit = context.read<RoomCubit>();
    final code = _code.text;
    if (code.length != 6 || _acceptingInvite || cubit.state is RoomLoading) {
      return;
    }
    if (code == _lastAttempt) {
      _codeFocus.requestFocus();
      return;
    }
    _lastAttempt = code;
    _codeFocus.unfocus();
    unawaited(
      cubit.joinRoom(roomCode: code, username: widget.session.currentUsername),
    );
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted ||
        _acceptingInvite ||
        context.read<RoomCubit>().state is RoomLoading) {
      return;
    }
    final digits = roomCodeDigits(data?.text ?? '');
    if (digits.isEmpty) return;
    final code = digits.length > 6 ? digits.substring(0, 6) : digits;
    if (code == _code.text) return;
    _code.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _codeChanged(code);
  }

  void _onRoomState(BuildContext context, RoomState state) {
    if (state is RoomError) {
      if (state.code == AppErrorCode.roomNotFound) {
        setState(() => _notFound = true);
      } else {
        // Not the code's fault (no network, room full): the button may try it
        // again.
        _lastAttempt = null;
        ErrorSnackBar.show(
          context,
          localizedErrorMessage(context.l10n, state.code),
        );
      }
    }
    if (state is RoomWithPlayerCreated) {
      context.go(AppRoutes.roomWaiting(state.room.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final invites = context.read<FriendInvitesCubit?>();
    final remaining = 6 - _code.text.length;
    final gold = Theme.of(context).brightness == Brightness.dark
        ? GameTokens.of(context).reward.gold
        : colors.textPrimary;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: BlocConsumer<RoomCubit, RoomState>(
              listener: _onRoomState,
              builder: (context, state) {
                final joining = state is RoomLoading;
                final busy = joining || _acceptingInvite;
                return Column(
                  children: [
                    PageHeader(title: l10n.joinCodePageTitle),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                        children: [
                          const JoinRoomHeader(),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 20, 14, 9),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(26),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  l10n.joinCodeQuestion,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall!
                                      .copyWith(fontSize: 22, height: 1.3),
                                ),
                                Text(
                                  l10n.joinCodeHelp,
                                  style: softText(context, size: 13),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 19),
                                RoomCodeInput(
                                  controller: _code,
                                  focusNode: _codeFocus,
                                  enabled: !busy,
                                  onChanged: _codeChanged,
                                  onSubmitted: _joinRoom,
                                ),
                                if (_notFound)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        l10n.roomNotFoundHelp,
                                        textAlign: TextAlign.center,
                                        style: softText(context),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: busy ? null : _pasteCode,
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                    padding: EdgeInsets.zero,
                                    foregroundColor: Colors.white,
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .labelLarge!
                                        .copyWith(fontSize: 14, height: 1.2),
                                  ),
                                  child: Ink(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 6,
                                    ),
                                    decoration: ShapeDecoration(
                                      color: busy
                                          ? colors.background
                                          : colors.surfaceLight,
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(l10n.joinCodePaste),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (invites != null)
                            JoinRoomInvites(
                              cubit: invites,
                              enabled: !joining,
                              onBusyChanged: (busy) =>
                                  setState(() => _acceptingInvite = busy),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (remaining > 0) ...[
                            Text(
                              l10n.joinCodeRemaining(remaining),
                              style: softText(context, color: gold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                          ],
                          GameButton(
                            label: l10n.joinCodeAction,
                            onPressed: remaining == 0 && !busy
                                ? _joinRoom
                                : null,
                            isLoading: joining,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
