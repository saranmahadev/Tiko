/// A notification to show at a time.
class Notice {
  const Notice(this.id, this.at, this.title, this.body);

  final int id;
  final DateTime at;
  final String title;
  final String body;
}
