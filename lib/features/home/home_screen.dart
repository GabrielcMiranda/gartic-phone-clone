import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/crash_reporter.dart';
import '../../core/theme.dart';
import '../../data/room_repository.dart';
import '../../data/session.dart';
import '../debug/crash_test_panel.dart';
import '../help/help_screen.dart';

const _timeout = Duration(seconds: 10);
const _offlineMessage = 'Sem conexão. Tente de novo.';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.session,
    required this.rooms,
    required this.reporter,
    required this.onEntered,
    super.key,
  });

  final Session session;
  final RoomRepository rooms;
  final CrashReporter reporter;
  final void Function(String code, String uid) onEntered;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  String get _trimmedName => _name.text.trim();

  bool get _hasName => _trimmedName.isNotEmpty;

  bool get _hasCode => normalizeCode(_code.text).isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _create() =>
      _run((uid) => widget.rooms.createRoom(uid: uid, name: _trimmedName));

  Future<void> _join() => _run((uid) async {
    final code = normalizeCode(_code.text);
    await widget.rooms.joinRoom(code: code, uid: uid, name: _trimmedName);
    return code;
  });

  Future<void> _run(Future<String> Function(String uid) action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? message;
    try {
      final (code, uid) = await () async {
        final uid = await widget.session.ensureSignedIn();
        return (await action(uid), uid);
      }().timeout(_timeout);
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onEntered(code, uid);
      return;
    } on RoomException catch (e) {
      message = switch (e.error) {
        JoinError.notFound => 'Sala não encontrada',
        JoinError.full => 'Sala cheia',
        JoinError.alreadyStarted => 'A partida já começou',
      };
    } catch (e, s) {
      message = _offlineMessage;
      unawaited(widget.reporter.recordError(e, s));
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const HelpScreen())),
            icon: const Icon(Icons.help_outline),
            label: const Text('Como jogar'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              'casseb-phone',
              textAlign: TextAlign.center,
              style: theme.textTheme.displayMedium?.copyWith(
                color: AppColors.primary,
              ),
            ),
            Text(
              'Telefone sem fio com desenhos',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextField(
              key: const Key('name'),
              controller: _name,
              enabled: !_busy,
              maxLength: 16,
              inputFormatters: [LengthLimitingTextInputFormatter(16)],
              decoration: const InputDecoration(labelText: 'Seu nome'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Nova partida', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Crie uma sala e passe o código aos amigos.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _hasName && !_busy ? _create : null,
                      child: const Text('Criar sala'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'ou',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Tenho um código', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('code'),
                      controller: _code,
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Código da sala',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _hasName && _hasCode && !_busy ? _join : null,
                      child: const Text('Entrar'),
                    ),
                  ],
                ),
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_error case final String error) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: AppColors.error),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      error,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
            CrashTestPanel(reporter: widget.reporter),
          ],
        ),
      ),
    );
  }
}
