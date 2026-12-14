import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Xadrez',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F1E8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F4D2A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const ChessBoardPage(),
    );
  }
}

enum ChessColor { white, black }

enum ChessPieceType { pawn, rook, knight, bishop, queen, king }

class Position {
  final int row;
  final int col;

  const Position(this.row, this.col);

  bool get isValid => row >= 0 && row < 8 && col >= 0 && col < 8;

  Position offset(int rowOffset, int colOffset) => Position(row + rowOffset, col + colOffset);

  @override
  bool operator ==(Object other) => other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);
}

class ChessPiece {
  final ChessColor color;
  final ChessPieceType type;

  const ChessPiece(this.color, this.type);

  bool get isWhite => color == ChessColor.white;

  String get symbol {
    const whitePieces = {
      ChessPieceType.pawn: '♙',
      ChessPieceType.rook: '♖',
      ChessPieceType.knight: '♘',
      ChessPieceType.bishop: '♗',
      ChessPieceType.queen: '♕',
      ChessPieceType.king: '♔',
    };

    const blackPieces = {
      ChessPieceType.pawn: '♟',
      ChessPieceType.rook: '♜',
      ChessPieceType.knight: '♞',
      ChessPieceType.bishop: '♝',
      ChessPieceType.queen: '♛',
      ChessPieceType.king: '♚',
    };

    return isWhite ? (whitePieces[type] ?? '') : (blackPieces[type] ?? '');
  }
}

class Move {
  final Position from;
  final Position to;
  final bool isCapture;
  final ChessPieceType? promotion;
  final bool isEnPassant;
  final bool isCastling;

  const Move({
    required this.from,
    required this.to,
    this.isCapture = false,
    this.promotion,
    this.isEnPassant = false,
    this.isCastling = false,
  });
}

class ChessGame {
  final List<List<ChessPiece?>> board;
  ChessColor currentTurn;
  bool whiteCanCastleKingSide;
  bool whiteCanCastleQueenSide;
  bool blackCanCastleKingSide;
  bool blackCanCastleQueenSide;
  Position? enPassantTarget;

  ChessGame._({
    required this.board,
    this.currentTurn = ChessColor.white,
    this.whiteCanCastleKingSide = true,
    this.whiteCanCastleQueenSide = true,
    this.blackCanCastleKingSide = true,
    this.blackCanCastleQueenSide = true,
    this.enPassantTarget,
  });

  factory ChessGame.initial() {
    final board = List<List<ChessPiece?>>.generate(8, (_) => List<ChessPiece?>.filled(8, null));

    final pieceOrder = [
      ChessPieceType.rook,
      ChessPieceType.knight,
      ChessPieceType.bishop,
      ChessPieceType.queen,
      ChessPieceType.king,
      ChessPieceType.bishop,
      ChessPieceType.knight,
      ChessPieceType.rook,
    ];

    for (var col = 0; col < 8; col++) {
      board[0][col] = ChessPiece(ChessColor.black, pieceOrder[col]);
      board[1][col] = ChessPiece(ChessColor.black, ChessPieceType.pawn);
      board[6][col] = ChessPiece(ChessColor.white, ChessPieceType.pawn);
      board[7][col] = ChessPiece(ChessColor.white, pieceOrder[col]);
    }

    return ChessGame._(board: board);
  }

  List<Move> legalMovesFor(Position from) {
    final piece = board[from.row][from.col];
    if (piece == null || piece.color != currentTurn) {
      return const [];
    }

    final result = <Move>[];
    for (final move in _pseudoLegalMovesFor(from, piece)) {
      final nextBoard = _cloneBoard(board);
      _applyMove(nextBoard, move);
      final kingPosition = _kingPositionFor(nextBoard, piece.color);
      if (kingPosition == null) continue;
      if (!_isSquareAttacked(nextBoard, kingPosition, piece.color == ChessColor.white ? ChessColor.black : ChessColor.white)) {
        result.add(move);
      }
    }
    return result;
  }

  bool makeMove(Position from, Position to, {ChessPieceType? promotion}) {
    final legalMoves = legalMovesFor(from);
    final selectedMove = legalMoves.firstWhere(
      (move) => move.to == to && (promotion == null || move.promotion == promotion),
      orElse: () => const Move(from: Position(-1, -1), to: Position(-1, -1)),
    );

    if (selectedMove.from == const Position(-1, -1)) {
      return false;
    }

    final piece = board[from.row][from.col];
    if (piece == null) {
      return false;
    }

    _applyMove(board, selectedMove, piece: piece);

    if (piece.type == ChessPieceType.king) {
      if (piece.color == ChessColor.white) {
        whiteCanCastleKingSide = false;
        whiteCanCastleQueenSide = false;
      } else {
        blackCanCastleKingSide = false;
        blackCanCastleQueenSide = false;
      }
    }

    if (piece.type == ChessPieceType.rook) {
      if (from == const Position(7, 0) && piece.color == ChessColor.white) {
        whiteCanCastleQueenSide = false;
      }
      if (from == const Position(7, 7) && piece.color == ChessColor.white) {
        whiteCanCastleKingSide = false;
      }
      if (from == const Position(0, 0) && piece.color == ChessColor.black) {
        blackCanCastleQueenSide = false;
      }
      if (from == const Position(0, 7) && piece.color == ChessColor.black) {
        blackCanCastleKingSide = false;
      }
    }

    if (selectedMove.isCastling) {
      if (piece.color == ChessColor.white) {
        whiteCanCastleKingSide = false;
        whiteCanCastleQueenSide = false;
      } else {
        blackCanCastleKingSide = false;
        blackCanCastleQueenSide = false;
      }
    }

    if (selectedMove.isEnPassant) {
      final capturedRow = from.row;
      final capturedCol = to.col;
      board[capturedRow][capturedCol] = null;
    }

    if (piece.type == ChessPieceType.pawn && (from.row - to.row).abs() == 2) {
      enPassantTarget = Position((from.row + to.row) ~/ 2, from.col);
    } else {
      enPassantTarget = null;
    }

    if (piece.type == ChessPieceType.pawn && (to.row == 0 || to.row == 7)) {
      board[to.row][to.col] = ChessPiece(piece.color, promotion ?? ChessPieceType.queen);
    }

    currentTurn = currentTurn == ChessColor.white ? ChessColor.black : ChessColor.white;
    return true;
  }

  List<Move> _pseudoLegalMovesFor(Position from, ChessPiece piece) {
    final moves = <Move>[];

    switch (piece.type) {
      case ChessPieceType.pawn:
        final direction = piece.isWhite ? -1 : 1;
        final oneStep = from.offset(direction, 0);
        if (oneStep.isValid && board[oneStep.row][oneStep.col] == null) {
          moves.add(Move(from: from, to: oneStep));
          final startRow = piece.isWhite ? 6 : 1;
          final twoStep = from.offset(direction * 2, 0);
          if (from.row == startRow && twoStep.isValid && board[twoStep.row][twoStep.col] == null) {
            moves.add(Move(from: from, to: twoStep));
          }
        }

        for (final colOffset in [-1, 1]) {
          final target = from.offset(direction, colOffset);
          if (!target.isValid) continue;
          final targetPiece = board[target.row][target.col];
          if (targetPiece != null && targetPiece.color != piece.color) {
            moves.add(Move(from: from, to: target, isCapture: true));
          }
          if (enPassantTarget != null && enPassantTarget == target) {
            moves.add(Move(from: from, to: target, isCapture: true, isEnPassant: true));
          }
        }
        break;

      case ChessPieceType.knight:
        const offsets = [
          (1, 2),
          (2, 1),
          (2, -1),
          (1, -2),
          (-1, -2),
          (-2, -1),
          (-2, 1),
          (-1, 2),
        ];
        for (final (rowDelta, colDelta) in offsets) {
          final target = from.offset(rowDelta, colDelta);
          if (!target.isValid) continue;
          final occupant = board[target.row][target.col];
          if (occupant == null || occupant.color != piece.color) {
            moves.add(Move(from: from, to: target, isCapture: occupant != null));
          }
        }
        break;

      case ChessPieceType.rook:
      case ChessPieceType.bishop:
      case ChessPieceType.queen:
        final directions = <(int, int)>[];
        if (piece.type == ChessPieceType.rook || piece.type == ChessPieceType.queen) {
          directions.addAll([(1, 0), (-1, 0), (0, 1), (0, -1)]);
        }
        if (piece.type == ChessPieceType.bishop || piece.type == ChessPieceType.queen) {
          directions.addAll([(1, 1), (1, -1), (-1, 1), (-1, -1)]);
        }

        for (final (rowDelta, colDelta) in directions) {
          var row = from.row + rowDelta;
          var col = from.col + colDelta;
          while (row >= 0 && row < 8 && col >= 0 && col < 8) {
            final target = Position(row, col);
            final occupant = board[row][col];
            if (occupant == null) {
              moves.add(Move(from: from, to: target));
            } else {
              if (occupant.color != piece.color) {
                moves.add(Move(from: from, to: target, isCapture: true));
              }
              break;
            }
            row += rowDelta;
            col += colDelta;
          }
        }
        break;

      case ChessPieceType.king:
        for (var rowDelta = -1; rowDelta <= 1; rowDelta++) {
          for (var colDelta = -1; colDelta <= 1; colDelta++) {
            if (rowDelta == 0 && colDelta == 0) continue;
            final target = from.offset(rowDelta, colDelta);
            if (!target.isValid) continue;
            final occupant = board[target.row][target.col];
            if (occupant == null || occupant.color != piece.color) {
              moves.add(Move(from: from, to: target, isCapture: occupant != null));
            }
          }
        }

        if (piece.isWhite) {
          if (whiteCanCastleKingSide && board[from.row][5] == null && board[from.row][6] == null && board[from.row][7] != null && board[from.row][7]!.type == ChessPieceType.rook && board[from.row][7]!.color == ChessColor.white) {
            if (!_isSquareAttacked(board, from, ChessColor.black) && !_isSquareAttacked(board, Position(from.row, 5), ChessColor.black) && !_isSquareAttacked(board, Position(from.row, 6), ChessColor.black)) {
              moves.add(Move(from: from, to: Position(from.row, 6), isCastling: true));
            }
          }
          if (whiteCanCastleQueenSide && board[from.row][1] == null && board[from.row][2] == null && board[from.row][3] == null && board[from.row][0] != null && board[from.row][0]!.type == ChessPieceType.rook && board[from.row][0]!.color == ChessColor.white) {
            if (!_isSquareAttacked(board, from, ChessColor.black) && !_isSquareAttacked(board, Position(from.row, 3), ChessColor.black) && !_isSquareAttacked(board, Position(from.row, 2), ChessColor.black)) {
              moves.add(Move(from: from, to: Position(from.row, 2), isCastling: true));
            }
          }
        } else {
          if (blackCanCastleKingSide && board[from.row][5] == null && board[from.row][6] == null && board[from.row][7] != null && board[from.row][7]!.type == ChessPieceType.rook && board[from.row][7]!.color == ChessColor.black) {
            if (!_isSquareAttacked(board, from, ChessColor.white) && !_isSquareAttacked(board, Position(from.row, 5), ChessColor.white) && !_isSquareAttacked(board, Position(from.row, 6), ChessColor.white)) {
              moves.add(Move(from: from, to: Position(from.row, 6), isCastling: true));
            }
          }
          if (blackCanCastleQueenSide && board[from.row][1] == null && board[from.row][2] == null && board[from.row][3] == null && board[from.row][0] != null && board[from.row][0]!.type == ChessPieceType.rook && board[from.row][0]!.color == ChessColor.black) {
            if (!_isSquareAttacked(board, from, ChessColor.white) && !_isSquareAttacked(board, Position(from.row, 3), ChessColor.white) && !_isSquareAttacked(board, Position(from.row, 2), ChessColor.white)) {
              moves.add(Move(from: from, to: Position(from.row, 2), isCastling: true));
            }
          }
        }
        break;
    }

    return moves;
  }

  Position? _kingPositionFor(List<List<ChessPiece?>> state, ChessColor color) {
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        final piece = state[row][col];
        if (piece != null && piece.color == color && piece.type == ChessPieceType.king) {
          return Position(row, col);
        }
      }
    }
    return null;
  }

  bool _isSquareAttacked(List<List<ChessPiece?>> state, Position target, ChessColor attackingColor) {
    final pawnDirection = attackingColor == ChessColor.white ? -1 : 1;
    for (final colOffset in [-1, 1]) {
      final pawnPosition = Position(target.row + pawnDirection, target.col + colOffset);
      if (!pawnPosition.isValid) continue;
      final piece = state[pawnPosition.row][pawnPosition.col];
      if (piece != null && piece.color == attackingColor && piece.type == ChessPieceType.pawn) {
        return true;
      }
    }

    const knightOffsets = [
      (1, 2), (2, 1), (2, -1), (1, -2),
      (-1, -2), (-2, -1), (-2, 1), (-1, 2),
    ];
    for (final (rowDelta, colDelta) in knightOffsets) {
      final pos = Position(target.row + rowDelta, target.col + colDelta);
      if (!pos.isValid) continue;
      final piece = state[pos.row][pos.col];
      if (piece != null && piece.color == attackingColor && piece.type == ChessPieceType.knight) {
        return true;
      }
    }

    const kingOffsets = [
      (1, 0), (-1, 0), (0, 1), (0, -1),
      (1, 1), (1, -1), (-1, 1), (-1, -1),
    ];
    for (final (rowDelta, colDelta) in kingOffsets) {
      final pos = Position(target.row + rowDelta, target.col + colDelta);
      if (!pos.isValid) continue;
      final piece = state[pos.row][pos.col];
      if (piece != null && piece.color == attackingColor && piece.type == ChessPieceType.king) {
        return true;
      }
    }

    final directions = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)];
    for (final (rowDelta, colDelta) in directions) {
      var row = target.row + rowDelta;
      var col = target.col + colDelta;
      while (row >= 0 && row < 8 && col >= 0 && col < 8) {
        final piece = state[row][col];
        if (piece == null) {
          row += rowDelta;
          col += colDelta;
          continue;
        }
        if (piece.color == attackingColor) {
          final isStraight = rowDelta == 0 || colDelta == 0;
          final isDiagonal = rowDelta != 0 && colDelta != 0;
          if ((isStraight && piece.type == ChessPieceType.rook) ||
              (isDiagonal && piece.type == ChessPieceType.bishop) ||
              ((isStraight || isDiagonal) && piece.type == ChessPieceType.queen)) {
            return true;
          }
        }
        break;
      }
    }

    return false;
  }

  List<List<ChessPiece?>> _cloneBoard(List<List<ChessPiece?>> source) {
    return source.map((row) => [...row]).toList();
  }

  void _applyMove(List<List<ChessPiece?>> targetBoard, Move move, {ChessPiece? piece}) {
    final movingPiece = piece ?? targetBoard[move.from.row][move.from.col];
    if (movingPiece == null) {
      return;
    }

    targetBoard[move.from.row][move.from.col] = null;
    if (move.isEnPassant) {
      targetBoard[move.from.row][move.to.col] = null;
    }
    if (move.isCastling) {
      if (move.to.col == 6) {
        final rook = targetBoard[move.from.row][7];
        targetBoard[move.from.row][7] = null;
        targetBoard[move.from.row][5] = rook;
      } else if (move.to.col == 2) {
        final rook = targetBoard[move.from.row][0];
        targetBoard[move.from.row][0] = null;
        targetBoard[move.from.row][3] = rook;
      }
    }
    targetBoard[move.to.row][move.to.col] = movingPiece;
    if (move.promotion != null) {
      targetBoard[move.to.row][move.to.col] = ChessPiece(movingPiece.color, move.promotion!);
    }
  }

  bool get isWhiteInCheck => _kingPositionFor(board, ChessColor.white) != null && _isSquareAttacked(board, _kingPositionFor(board, ChessColor.white)!, ChessColor.black);
  bool get isBlackInCheck => _kingPositionFor(board, ChessColor.black) != null && _isSquareAttacked(board, _kingPositionFor(board, ChessColor.black)!, ChessColor.white);
}

class ChessBoardPage extends StatefulWidget {
  const ChessBoardPage({super.key});

  @override
  State<ChessBoardPage> createState() => _ChessBoardPageState();
}

class _ChessBoardPageState extends State<ChessBoardPage> {
  final ChessGame _game = ChessGame.initial();
  Position? _selected;
  final Set<Position> _legalMoves = {};
  final TextEditingController _whiteNameController = TextEditingController(text: 'Brancas');
  final TextEditingController _blackNameController = TextEditingController(text: 'Pretas');

  String get _whitePlayerName => _whiteNameController.text.trim().isEmpty ? 'Brancas' : _whiteNameController.text.trim();
  String get _blackPlayerName => _blackNameController.text.trim().isEmpty ? 'Pretas' : _blackNameController.text.trim();

  @override
  void dispose() {
    _whiteNameController.dispose();
    _blackNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final whiteName = _whitePlayerName;
    final blackName = _blackPlayerName;

    final statusText = _game.isWhiteInCheck
        ? 'Xeque para $whiteName'
        : _game.isBlackInCheck
            ? 'Xeque para $blackName'
            : 'Turno de ${_game.currentTurn == ChessColor.white ? whiteName : blackName}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Xadrez'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1F4D2A), Color(0xFF2D6A3E)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Partida',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PlayerNameField(
                        label: 'Jogador 1',
                        controller: _whiteNameController,
                        color: const Color(0xFFEAE8E2),
                        textColor: Colors.black87,
                        accent: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PlayerNameField(
                        label: 'Jogador 2',
                        controller: _blackNameController,
                        color: const Color(0xFF1F1F1F),
                        textColor: Colors.white,
                        accent: Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.brown.shade900, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 64,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                    ),
                    itemBuilder: (context, index) {
                      final row = index ~/ 8;
                      final col = index % 8;
                      final position = Position(row, col);
                      final piece = _game.board[row][col];
                      final isDarkTile = (row + col) % 2 == 1;
                      final isSelected = _selected == position;
                      final isLegalTarget = _legalMoves.contains(position);

                      return GestureDetector(
                        onTap: () => _handleTileTap(position),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: isDarkTile ? const Color(0xFFB58A5B) : const Color(0xFFEAD7B6),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.orange
                                  : isLegalTarget
                                      ? Colors.green
                                      : Colors.transparent,
                              width: isSelected || isLegalTarget ? 3 : 0,
                            ),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (isLegalTarget)
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2E7D32),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (piece != null)
                                Text(
                                  piece.symbol,
                                  style: TextStyle(
                                    fontSize: 30,
                                    color: piece.isWhite ? Colors.white : Colors.black,
                                    shadows: const [Shadow(color: Colors.black54, blurRadius: 2)],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleTileTap(Position position) {
    final piece = _game.board[position.row][position.col];

    setState(() {
      if (_selected == null) {
        if (piece != null && piece.color == _game.currentTurn) {
          _selected = position;
          _legalMoves
            ..clear()
            ..addAll(_game.legalMovesFor(position).map((move) => move.to));
        }
        return;
      }

      if (_legalMoves.contains(position)) {
        final moved = _game.makeMove(_selected!, position);
        if (moved) {
          _selected = null;
          _legalMoves.clear();
          return;
        }
      }

      if (piece != null && piece.color == _game.currentTurn) {
        _selected = position;
        _legalMoves
          ..clear()
          ..addAll(_game.legalMovesFor(position).map((move) => move.to));
      } else {
        _selected = null;
        _legalMoves.clear();
      }
    });
  }
}
class _PlayerNameField extends StatelessWidget {
  const _PlayerNameField({
    required this.label,
    required this.controller,
    required this.color,
    required this.textColor,
    required this.accent,
  });

  final String label;
  final TextEditingController controller;
  final Color color;
  final Color textColor;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.7), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: textColor.withOpacity(0.7),
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: label,
              hintStyle: TextStyle(
                color: textColor.withOpacity(0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}