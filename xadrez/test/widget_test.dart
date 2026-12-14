import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez/main.dart';

void main() {
  test('Peão branco inicia com dois movimentos válidos', () {
    final game = ChessGame.initial();

    final moves = game.legalMovesFor(const Position(6, 4));

    expect(moves.map((move) => move.to), containsAll([const Position(5, 4), const Position(4, 4)]));
  });

  test('Peão não pode avançar se a casa está ocupada', () {
    final game = ChessGame.initial();
    game.board[5][4] = ChessPiece(ChessColor.black, ChessPieceType.pawn);

    final moves = game.legalMovesFor(const Position(6, 4));

    expect(moves.map((move) => move.to), isNot(contains(const Position(5, 4))));
  });

  test('Jogada simples alterna a vez do jogador', () {
    final game = ChessGame.initial();

    final moved = game.makeMove(const Position(6, 4), const Position(5, 4));

    expect(moved, isTrue);
    expect(game.currentTurn, ChessColor.black);
  });
}