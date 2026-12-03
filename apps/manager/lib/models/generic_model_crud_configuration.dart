import 'package:flutter/material.dart';

typedef ModelFilterFunction<T> = bool Function(T data);
typedef ModelEditorWidgetCreatorFunction<T> = Widget Function({T? model});
typedef ModelDeleteMessageCreatorFunction<T> = String Function({T model});
typedef ModelHumanReadableResolverFunction<T> = String Function({T model});

class GenericModelCrudConfiguration<T> {
  final String modelTitle;
  final String addButtonTitle;
  final String searchFieldText;
  final ModelFilterFunction<T> filterFunction;
  final ModelEditorWidgetCreatorFunction<T> modelEditorWidgetCreatorFunction;
  final ModelDeleteMessageCreatorFunction<T> modelDeleteMessageCreatorFunction;
  final ModelHumanReadableResolverFunction<T> modelHumanReadableResolverFunction;
  final List<int> availableRowsPerPage = [5, 10, 20, 50];

  GenericModelCrudConfiguration({
    required this.modelTitle,
    required this.addButtonTitle,
    required this.searchFieldText,
    required this.filterFunction,
    required this.modelEditorWidgetCreatorFunction,
    required this.modelDeleteMessageCreatorFunction,
    required this.modelHumanReadableResolverFunction,
  });
}
