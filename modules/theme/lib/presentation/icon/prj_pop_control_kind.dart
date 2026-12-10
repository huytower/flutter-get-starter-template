/// What a [PrjPopControlShape] draws on its ball.
enum PrjPopControlKind {
  /// Rounded strokes, shrunk onto the ball.
  stroke,

  /// Filled shapes, shrunk onto the ball.
  fill,

  /// An empty selection control (radio, check box): a pale socket.
  socket,
}
