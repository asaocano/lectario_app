/// Cantidad de libros del usuario en cada sección de su biblioteca.
class LibraryStats {
  final int wantToRead;
  final int favorites;
  final int read;

  const LibraryStats({
    this.wantToRead = 0,
    this.favorites = 0,
    this.read = 0,
  });
}
