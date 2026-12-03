/// Stock wording shared by every screen, the same as format.js of the web:
/// books come in "ejemplares", never "piezas".
library;

/// "1 ejemplar" / "3 ejemplares".
String formatCopies(int count) =>
    count == 1 ? '1 ejemplar' : '$count ejemplares';

/// "1 librería" / "3 librerías".
String formatStores(int count) =>
    count == 1 ? '1 librería' : '$count librerías';

/// Label of low stock: "Último ejemplar" / "Últimos 2".
String lastCopiesLabel(int count) =>
    count == 1 ? 'Último ejemplar' : 'Últimos $count';
