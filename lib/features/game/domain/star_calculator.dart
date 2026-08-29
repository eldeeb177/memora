int calculateStars({required int slotCount, required int movesCount}) {
  switch (slotCount) {
    case 4:
      if (movesCount <= 4) return 3;
      if (movesCount <= 7) return 2;
      return 1;
    case 5:
      if (movesCount <= 5) return 3;
      if (movesCount <= 8) return 2;
      return 1;
    case 6:
      if (movesCount <= 7) return 3;
      if (movesCount <= 11) return 2;
      return 1;
    case 7:
      if (movesCount <= 9) return 3;
      if (movesCount <= 14) return 2;
      return 1;
    case 8:
      if (movesCount <= 11) return 3;
      if (movesCount <= 17) return 2;
      return 1;
    case 9:
      if (movesCount <= 13) return 3;
      if (movesCount <= 20) return 2;
      return 1;
    case 10:
      if (movesCount <= 16) return 3;
      if (movesCount <= 24) return 2;
      return 1;
    case 11:
      if (movesCount <= 19) return 3;
      if (movesCount <= 28) return 2;
      return 1;
    case 12:
      if (movesCount <= 22) return 3;
      if (movesCount <= 32) return 2;
      return 1;
    default:
      if (movesCount <= slotCount + 2) return 3;
      if (movesCount <= slotCount * 2) return 2;
      return 1;
  }
} 