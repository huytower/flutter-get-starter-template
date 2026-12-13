abstract interface class CategoryChangeProvider {
  void addChangeListener(void Function() listener);

  void removeChangeListener(void Function() listener);
}
