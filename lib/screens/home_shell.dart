import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';

enum _View { menu, campaign, arcade, profile, pro }

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  StorageService? store;
  UserProfile? user;
  bool guest = false;
  UserProgress progress = const UserProgress();
  _View view = _View.menu;
  bool loading = true;

  // auth form
  bool isRegister = false;
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final verifyCtrl = TextEditingController();
  String? authError;
  String? authNotice;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final s = await StorageService.create();
    final session = s.getSession();
    UserProfile? u;
    bool g = false;
    UserProgress p = const UserProgress();
    if (session['userId'] != null) {
      final users = s.getUsers();
      final id = session['userId'] as String;
      u = users.where((x) => x.id == id).cast<UserProfile?>().firstWhere((x) => true, orElse: () => null);
      if (u != null) p = s.getProgress(u.id);
    } else if (session['guest'] == true) {
      g = true;
      p = s.getProgress('guest');
    }
    setState(() {
      store = s;
      user = u;
      guest = g;
      progress = p;
      loading = false;
    });
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    verifyCtrl.dispose();
    super.dispose();
  }

  bool get isAuthed => user != null || guest;
  String get displayName => user?.name ?? (guest ? 'Ospite' : '');
  String get plan => user?.plan ?? 'free';
  String get progressKey => user?.id ?? 'guest';

  Future<void> _register() async {
    final s = store!;
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim().toLowerCase();
    final pass = passCtrl.text.trim();
    setState(() { authError = null; authNotice = null; });
    if (name.length < 2) { setState(() => authError = 'Inserisci un nome (almeno 2 caratteri).'); return; }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) { setState(() => authError = 'Inserisci un\'email valida.'); return; }
    if (pass.length < 4) { setState(() => authError = 'La password deve avere almeno 4 caratteri.'); return; }
    final users = s.getUsers();
    if (users.any((u) => u.email.toLowerCase() == email)) { setState(() => authError = 'Esiste già un account con questa email.'); return; }
    final code = (100000 + DateTime.now().millisecondsSinceEpoch % 900000).toString();
    final newUser = UserProfile(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      password: pass,
      createdAt: DateTime.now().toIso8601String(),
      plan: 'free',
      emailVerified: false,
      verificationCode: code,
    );
    users.add(newUser);
    await s.saveUsers(users);
    await s.saveSession(userId: newUser.id);
    final p = s.getProgress(newUser.id);
    setState(() {
      user = newUser;
      guest = false;
      progress = p;
      view = _View.menu;
      nameCtrl.clear(); emailCtrl.clear(); passCtrl.clear();
      verifyCtrl.clear();
      authNotice = 'Account creato! Codice verifica (demo): $code. Inseriscilo nel profilo per verificare l\'email.';
    });
  }

  Future<void> _login() async {
    final s = store!;
    final email = emailCtrl.text.trim().toLowerCase();
    final pass = passCtrl.text.trim();
    setState(() { authError = null; authNotice = null; });
    final users = s.getUsers();
    final found = users.where((u) => u.email.toLowerCase() == email && u.password == pass).cast<UserProfile?>().firstWhere((x) => true, orElse: () => null);
    if (found == null) { setState(() => authError = 'Email o password non corretti.'); return; }
    await s.saveSession(userId: found.id);
    final p = s.getProgress(found.id);
    setState(() { user = found; guest = false; progress = p; view = _View.menu; emailCtrl.clear(); passCtrl.clear(); });
  }

  Future<void> _guest() async {
    final s = store!;
    await s.saveSession(guest: true);
    final p = s.getProgress('guest');
    setState(() { user = null; guest = true; progress = p; view = _View.menu; });
  }

  Future<void> _logout() async {
    await store!.clearSession();
    setState(() { user = null; guest = false; progress = const UserProgress(); view = _View.menu; authNotice = 'Sessione chiusa.'; });
  }

  Future<void> _onSolved({required bool isArcade, required int levelId, required int xpEarned, required bool campaignSolved}) async {
    final next = _applyProgress(progress, isArcade: isArcade, levelId: levelId, xpEarned: xpEarned);
    setState(() => progress = next);
    await store!.saveProgress(progressKey, next);
  }

  UserProgress _applyProgress(UserProgress prev, {required bool isArcade, required int levelId, required int xpEarned}) {
    final campaignSolved = List<int>.from(prev.campaignSolved);
    if (!isArcade && !campaignSolved.contains(levelId)) campaignSolved.add(levelId);
    final badges = List<String>.from(prev.badges);
    final solved = prev.solved + 1;
    final xp = prev.xp + xpEarned;
    void add(String b) { if (!badges.contains(b)) badges.add(b); }
    if (solved >= 1) add('Primo colpo');
    if (solved >= 10) add('Mente calda');
    if (campaignSolved.length >= 12) add('Campagna completa');
    if (xp >= 200) add('200 XP');
    if (user?.plan == 'pro') add('Membro Pro');
    return prev.copyWith(xp: xp, solved: solved, campaignSolved: campaignSolved, badges: badges);
  }

  Future<void> _upgradeProDemo({String planType = 'monthly'}) async {
    if (user == null) {
      setState(() { authNotice = 'Crea un account per attivare il piano Pro (demo).'; isRegister = true; });
      return;
    }
    if (!user!.emailVerified) {
      setState(() { authNotice = 'Verifica prima la tua email dal Profilo per attivare il piano Pro.'; view = _View.profile; });
      return;
    }
    final users = store!.getUsers();
    final idx = users.indexWhere((u) => u.id == user!.id);
    if (idx >= 0) {
      final updated = users[idx].copyWith(plan: 'pro');
      users[idx] = updated;
      await store!.saveUsers(users);
      setState(() { user = updated; authNotice = 'Piano Pro (${planType == 'weekly' ? '2,49€/settimana' : '4,99€/mese'}) attivato in modalità demo su questo dispositivo.'; });
    }
  }

  Future<void> _verifyEmail() async {
    if (user == null) return;
    final code = verifyCtrl.text.trim();
    if (code.isEmpty) { setState(() => authNotice = 'Inserisci il codice di verifica.'); return; }
    if (code != user!.verificationCode) { setState(() => authNotice = 'Codice non valido. Controlla e riprova.'); return; }
    final users = store!.getUsers();
    final idx = users.indexWhere((u) => u.id == user!.id);
    if (idx >= 0) {
      final updated = users[idx].copyWith(emailVerified: true, verificationCode: '');
      users[idx] = updated;
      await store!.saveUsers(users);
      setState(() { user = updated; authNotice = 'Email verificata con successo ✅'; verifyCtrl.clear(); });
    }
  }

  Future<void> _resendVerificationCode() async {
    if (user == null) return;
    final code = (100000 + DateTime.now().millisecondsSinceEpoch % 900000).toString();
    final users = store!.getUsers();
    final idx = users.indexWhere((u) => u.id == user!.id);
    if (idx >= 0) {
      final updated = users[idx].copyWith(verificationCode: code, emailVerified: false);
      users[idx] = updated;
      await store!.saveUsers(users);
      setState(() { user = updated; authNotice = 'Nuovo codice verifica (demo): $code'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (view == _View.campaign || view == _View.arcade) {
      return GameScreen(
        startArcade: view == _View.arcade,
        playerName: displayName,
        isPro: plan == 'pro',
        onSolved: _onSolved,
        onExit: () => setState(() => view = _View.menu),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (!isAuthed) _authView() else _authedView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(
        children: [
          InkWell(
            onTap: () => setState(() => view = _View.menu),
            child: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const Text('∑', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text.rich(TextSpan(children: [
                    TextSpan(text: 'Math', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white)),
                    TextSpan(text: 'Deck', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF818CF8))),
                  ])),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)),
                    child: const Text('BETA', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  ),
                ]),
                const Text('ALLENAMENTO MENTALE', style: TextStyle(color: Color(0xFF64748B), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
              ]),
            ]),
          ),
          const Spacer(),
          if (isAuthed) ...[
            if (MediaQuery.of(context).size.width > 500)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: plan == 'pro' ? AppColors.amber.withOpacity(0.15) : AppColors.surface2,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: plan == 'pro' ? AppColors.amber.withOpacity(0.35) : AppColors.border),
                ),
                child: Text(plan.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: plan == 'pro' ? AppColors.amber : AppColors.muted)),
              ),
            TextButton(onPressed: () => setState(() => view = _View.profile), child: const Text('Profilo')),
            TextButton(onPressed: _logout, child: const Text('Esci', style: TextStyle(color: AppColors.muted))),
          ] else
            const Text('Accedi per salvare i progressi', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _authView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
          child: const Text('PER MEDIE E SUPERIORI', style: TextStyle(color: Color(0xFF818CF8), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
        ),
        const SizedBox(height: 16),
        const Text('Il calcolo mentale', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1.1)),
        const Text('diventa una sfida.', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1.1, color: Color(0xFF818CF8))),
        const SizedBox(height: 14),
        const Text(
          'Combina le carte, rispetta i limiti e raggiungi il numero target. Ogni livello sblocca curiosità su matematica, scienza e logica.',
          style: TextStyle(color: AppColors.muted, fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 18),
        Row(children: [
          _featureMini('🃏', 'Carte & vincoli'),
          const SizedBox(width: 8),
          _featureMini('⏱️', 'Sfide a tempo'),
          const SizedBox(width: 8),
          _featureMini('🔓', 'Segreti sbloccabili'),
        ]),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: _authTab('Accedi', !isRegister, () => setState(() { isRegister = false; authError = null; }))),
              const SizedBox(width: 8),
              Expanded(child: _authTab('Crea account', isRegister, () => setState(() { isRegister = true; authError = null; }))),
            ]),
            const SizedBox(height: 18),
            Text(isRegister ? 'Crea il tuo profilo' : 'Bentornato', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(isRegister ? 'Salva XP, livelli e segreti sbloccati.' : 'Accedi per continuare i tuoi progressi.', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 14),
            if (authError != null) _notice(authError!, isError: true),
            if (authNotice != null) _notice(authNotice!, isError: false),
            if (isRegister) ...[
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome', hintText: 'Es. Alex')),
              const SizedBox(height: 10),
            ],
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email', hintText: 'nome@scuola.it'), keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 10),
            TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Password', hintText: 'Almeno 4 caratteri'), obscureText: true),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: isRegister ? _register : _login, child: Text(isRegister ? 'Crea account' : 'Accedi'))),
            const SizedBox(height: 12),
            Row(children: const [Expanded(child: Divider(color: AppColors.border)), Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OPPURE', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.w700))), Expanded(child: Divider(color: AppColors.border))]),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton(onPressed: _guest, style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: AppColors.border), padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('Continua come ospite'))),
            const SizedBox(height: 10),
            const Text('Demo locale: account e progressi sono salvati solo su questo dispositivo. Nessun server richiesto.', style: TextStyle(color: Color(0xFF64748B), fontSize: 11, height: 1.4)),
          ]),
        ),
      ],
    );
  }

  Widget _authedView() {
    if (view == _View.profile) return _profileView();
    if (view == _View.pro) return _proView();
    return _menuView();
  }

  Widget _menuView() {
    final xp = StorageService.levelFromXp(progress.xp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text('Menu principale', style: TextStyle(color: Color(0xFF818CF8), fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Pronto a giocare, $displayName?', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, height: 1.15)),
        const SizedBox(height: 6),
        const Text('Scegli una modalità e allena il calcolo mentale.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Livello ${xp.level}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${xp.current}/${xp.next} XP', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: (xp.current / xp.next).clamp(0, 1), minHeight: 9, backgroundColor: const Color(0xFF1E293B), color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text('${progress.xp} XP totali • ${progress.solved} sfide risolte', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            _menuCard('🗺️', 'Campagna', '12 livelli con regole diverse e segreti da sbloccare.', '${progress.campaignSolved.length}/12 completati', AppColors.primary, () => setState(() => view = _View.campaign)),
            _menuCard('🎲', 'Arcade Infinita', 'Sfide generate al volo, sempre risolvibili.', plan == 'pro' ? 'Facile/Media/Difficile sbloccate' : 'Free: Facile • Pro: tutte', AppColors.accent, () => setState(() => view = _View.arcade)),
            _menuCard('📊', 'Profilo & Stats', 'XP, badge, progressi e segreti raccolti.', '${progress.badges.length} badge ottenuti', const Color(0xFF94A3B8), () => setState(() => view = _View.profile)),
            _menuCard('⭐', 'Versione Pro', 'Modalità avanzate, classi e strumenti per insegnanti.', 'Scopri i piani', AppColors.amber, () => setState(() => view = _View.pro)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface.withOpacity(0.7), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
          child: Row(children: [
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Consiglio rapido', style: TextStyle(fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Quando il target è difficile, costruisci prima un numero vicino e poi aggiusta con +/-.', style: TextStyle(color: AppColors.muted, height: 1.4)),
            ])),
            const SizedBox(width: 10),
            ElevatedButton(onPressed: () => setState(() => view = _View.arcade), child: const Text('Gioca ora')),
          ]),
        ),
      ],
    );
  }

  Widget _profileView() {
    final xp = StorageService.levelFromXp(progress.xp);
    final verified = user?.emailVerified ?? false;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      TextButton.icon(onPressed: () => setState(() => view = _View.menu), icon: const Icon(Icons.arrow_back, size: 16), label: const Text('Menu')),
      const SizedBox(height: 8),
      if (authNotice != null) _notice(authNotice!, isError: false),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Row(children: [
            CircleAvatar(radius: 28, backgroundColor: AppColors.primary.withOpacity(0.25), child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : 'G', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFC7D2FE)))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(user?.email ?? 'Modalità ospite', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 6, children: [
                _pill('Piano ${plan.toUpperCase()}', plan == 'pro' ? AppColors.amber : AppColors.muted),
                if (user != null) _pill(verified ? 'Email verificata' : 'Email da verificare', verified ? AppColors.accent : AppColors.red),
              ]),
            ])),
          ]),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Livello ${xp.level}', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${xp.current}/${xp.next} XP', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(999), child: LinearProgressIndicator(value: (xp.current / xp.next).clamp(0, 1), minHeight: 10, backgroundColor: const Color(0xFF1E293B), color: AppColors.primary)),
        ]),
      ),
      const SizedBox(height: 12),
      if (user != null && !verified)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: const Color(0xFF2A1B05), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.amber.withOpacity(0.35))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Verifica la tua email', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.amber)),
            const SizedBox(height: 6),
            const Text('Inserisci il codice di verifica ricevuto in fase di registrazione (demo locale). La verifica è richiesta per attivare il Pro.', style: TextStyle(color: Color(0xFFFDE68A), height: 1.4)),
            const SizedBox(height: 10),
            TextField(controller: verifyCtrl, decoration: const InputDecoration(labelText: 'Codice verifica', hintText: 'Es. 123456'), keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            Row(children: [
              ElevatedButton(onPressed: _verifyEmail, child: const Text('Verifica email')),
              const SizedBox(width: 8),
              TextButton(onPressed: _resendVerificationCode, child: const Text('Genera nuovo codice')),
            ]),
          ]),
        ),
      Row(children: [
        _profileStat('XP totali', '${progress.xp}', AppColors.accent),
        const SizedBox(width: 10),
        _profileStat('Risolte', '${progress.solved}', Colors.white),
        const SizedBox(width: 10),
        _profileStat('Campagna', '${progress.campaignSolved.length}/12', const Color(0xFF818CF8)),
      ]),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Badge', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (progress.badges.isEmpty)
            const Text('Nessun badge ancora. Risolvi una sfida per ottenere il primo!', style: TextStyle(color: AppColors.muted))
          else
            Wrap(spacing: 8, runSpacing: 8, children: progress.badges.map((b) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppColors.amber.withOpacity(0.1), borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.amber.withOpacity(0.25))),
              child: Text('🏅 $b', style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w700)),
            )).toList()),
        ]),
      ),
    ]);
  }

  Widget _proView() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      TextButton.icon(onPressed: () => setState(() => view = _View.menu), icon: const Icon(Icons.arrow_back, size: 16), label: const Text('Menu')),
      const SizedBox(height: 6),
      const Center(child: Text('PIANI', style: TextStyle(color: AppColors.amber, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2))),
      const SizedBox(height: 8),
      const Center(child: Text('Sblocca tutto il potenziale di MathDeck', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900))),
      const SizedBox(height: 8),
      const Center(child: Text('Scegli il piano giusto: settimanale per provare, mensile per allenarti con continuità.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.5))),
      const SizedBox(height: 16),
      if (authNotice != null) _notice(authNotice!, isError: false),
      _planCard(
        name: 'Free',
        price: '0€',
        period: '/sempre',
        desc: 'Per iniziare ad allenarsi.',
        features: const [
          'Campagna: primi 6 livelli',
          'Arcade: modalità Facile',
          '3 soluzioni/hint al giorno',
          'Progressi locali sul dispositivo',
          'Segreti/curiosità sbloccabili',
        ],
        cta: plan == 'pro' ? 'Free incluso' : 'Piano attuale',
        highlighted: false,
        onTap: null,
      ),
      const SizedBox(height: 12),
      _planCard(
        name: 'Pro Studente (Mensile)',
        price: '4,99€',
        period: '/mese',
        desc: 'Il meglio per una routine stabile.',
        features: const [
          'Tutta la campagna (12 livelli)',
          'Arcade Facile + Media + Difficile',
          'Soluzioni/hint illimitati',
          'Allenamento personalizzato (scegli difficoltà)',
          'Statistiche profilo (XP, badge, progressi)',
          'Sblocco badge Pro',
          'Priorità alle nuove modalità (aggiornamenti futuri)',
        ],
        cta: user?.plan == 'pro' ? 'Pro attivo (demo)' : 'Attiva Pro Mensile (demo)',
        highlighted: true,
        onTap: () => _upgradeProDemo(planType: 'monthly'),
      ),
      const SizedBox(height: 12),
      _planCard(
        name: 'Pro Studente (Settimanale)',
        price: '2,49€',
        period: '/settimana',
        desc: 'Perfetto per testare prima di impegnarti.',
        features: const [
          'Tutti i benefici Pro',
          'Sblocco immediato di tutti i 12 livelli',
          'Arcade completa con difficoltà avanzate',
          'Ideale per preparare una verifica/interrogazione',
          'Disdici quando vuoi (nello store reale)',
        ],
        cta: user?.plan == 'pro' ? 'Pro attivo (demo)' : 'Attiva Pro Settimanale (demo)',
        highlighted: false,
        onTap: () => _upgradeProDemo(planType: 'weekly'),
      ),
      const SizedBox(height: 12),
      _planCard(
        name: 'Scuola / Classe',
        price: 'Su richiesta',
        period: '',
        desc: 'Per docenti e laboratori di matematica.',
        features: const [
          'Tutto di Pro',
          'Dashboard docente con progressi classe',
          'Tornei in classe in tempo reale',
          'Compiti/missioni assegnabili',
          'Report per studente',
          'Gestione gruppi/classi',
          'Modalità proiettore (gara a squadre)',
        ],
        cta: 'Contatta (demo)',
        highlighted: false,
        onTap: () => setState(() => authNotice = 'Piano Scuola: contatto demo (integrazione futura).'),
      ),
      const SizedBox(height: 14),
      _infoCard('Benefici reali già attivi nella beta', 'Il Pro sblocca davvero: livelli 7-12 della campagna, difficoltà Media/Difficile in Arcade e soluzioni/hint illimitati. L\'acquisto reale va collegato a Google Play / App Store al momento della pubblicazione.'),
      const SizedBox(height: 10),
      _infoCard('Perché Pro funziona', 'Allenamenti brevi (3-5 minuti), difficoltà progressiva e feedback immediato: perfetto per la routine quotidiana.'),
      const SizedBox(height: 10),
      _infoCard('Sicuro per la scuola', 'Account studente, niente chat pubblica, contenuti educativi e metriche solo didattiche (in versione reale).'),
    ]);
  }

  // --- small UI helpers ---
  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(999), border: Border.all(color: color.withOpacity(0.35))),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _featureMini(String emoji, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.surface.withOpacity(0.8), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _authTab(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: active ? AppColors.primary : Colors.transparent, borderRadius: BorderRadius.circular(10)),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.muted)),
      ),
    );
  }

  Widget _notice(String msg, {required bool isError}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFF3B1111) : const Color(0xFF052E1F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isError ? const Color(0xFFF87171).withOpacity(0.4) : const Color(0xFF34D399).withOpacity(0.4)),
      ),
      child: Text(msg, style: TextStyle(color: isError ? const Color(0xFFFEE2E2) : const Color(0xFFD1FAE5))),
    );
  }

  Widget _menuCard(String emoji, String title, String desc, String footer, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.25))),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Expanded(child: Text(desc, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35))),
          Text(footer, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _profileStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
      ),
    );
  }

  Widget _planCard({required String name, required String price, required String period, required String desc, required List<String> features, required String cta, required bool highlighted, VoidCallback? onTap}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFF1A1F4A) : AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: highlighted ? AppColors.primary.withOpacity(0.6) : AppColors.border, width: highlighted ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (highlighted)
          Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(999)), child: const Text('CONSIGLIATO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800))),
        Text(name, style: TextStyle(color: highlighted ? const Color(0xFFA5B4FC) : AppColors.muted, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(price, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          if (period.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4, left: 2), child: Text(period, style: const TextStyle(color: AppColors.muted))),
        ]),
        const SizedBox(height: 6),
        Text(desc, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 12),
        ...features.map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('✓ ', style: TextStyle(color: highlighted ? const Color(0xFF818CF8) : AppColors.accent, fontWeight: FontWeight.w800)),
            Expanded(child: Text(f, style: const TextStyle(height: 1.35))),
          ]),
        )),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: onTap == null
              ? OutlinedButton(onPressed: null, child: Text(cta))
              : ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(backgroundColor: highlighted ? AppColors.primary : AppColors.surface2, foregroundColor: Colors.white), child: Text(cta)),
        ),
      ]),
    );
  }

  Widget _infoCard(String title, String desc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface.withOpacity(0.7), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(desc, style: const TextStyle(color: AppColors.muted, height: 1.45)),
      ]),
    );
  }
}
