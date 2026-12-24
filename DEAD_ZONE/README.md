# DEAD ZONE — protótipo Android

Projeto inicial de survival horror FPS em Godot 4.

## Incluído
- Cena 3D principal com corredor de hospital simplificado.
- Jogador em primeira pessoa com movimento WASD e câmera por mouse/toque.
- Raycast de tiro, munição e recarga.
- Zumbis perseguem o jogador e causam dano ao alcançar distância de ataque.
- HUD com vida, munição, botão de tiro e recarga.
- Objetivo da fase: eliminar 5 infectados.
- Renderizador Compatibility para Android.

## Abrir no Godot
1. Instale Godot 4.3.
2. Importe este diretório selecionando `project.godot`.
3. Execute com F6/F5.

## APK
O workflow do GitHub Actions compila um APK Android de depuração e publica o arquivo como artefato da execução. O projeto usa geometria provisória; ainda não é uma versão comercial ou visualmente finalizada.

## Controles
- PC: WASD, mouse para olhar, clique esquerdo para atirar.
- Android: arraste o lado direito da tela para olhar; botões ATIRAR e RECARREGAR na HUD.
- O joystick virtual de movimento ainda precisa ser implementado.
