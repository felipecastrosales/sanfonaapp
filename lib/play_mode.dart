/// Modo de interação com a sanfona (áudio + sensores).
enum PlayMode {
  /// Movimento vertical (acelerômetro): cada “fôlego” dispara o som.
  motion,

  /// Loop contínuo, sem depender do sensor.
  loop,

  /// Um toque por clique no botão.
  single,

  /// Rotação (giroscópio): dispara e altera velocidade do áudio.
  rotation,
}
