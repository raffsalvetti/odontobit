abstract class GenericCrudService<T> {
  Future<List<T>> getModels({String? searchQuery});
  Future<T> addModel(T model);
  Future<T> updateModel(T model);
  Future<void> deleteModel(int modelId);
}