import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _steps = [
    (Icons.edit, 'Escreva uma frase.'),
    (Icons.brush, 'Desenhe a frase que você recebeu.'),
    (Icons.visibility, 'Descreva o desenho que você recebeu.'),
    (Icons.photo_album, 'No fim, veja no álbum como tudo mudou.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Como jogar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (i, (icon, text)) in _steps.indexed)
            ListTile(
              leading: CircleAvatar(child: Icon(icon)),
              title: Text('${i + 1}. $text'),
            ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.timer),
            title: Text('Tempo: 60 s para escrever, 90 s para desenhar.'),
          ),
          const ListTile(
            leading: Icon(Icons.group),
            title: Text('De 2 a 8 jogadores, cada um no seu aparelho.'),
          ),
        ],
      ),
    );
  }
}
