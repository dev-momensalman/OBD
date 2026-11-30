import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/i_workshops_repository.dart';
import 'workshops_state.dart';

class WorkshopsCubit extends Cubit<WorkshopsState> {
  final IWorkshopsRepository _repository;

  WorkshopsCubit(this._repository) : super(const WorkshopsInitial());

  Future<void> fetchServiceCenters({String? query}) async {
    emit(const WorkshopsLoading());
    final result = await _repository.getServiceCenters(query: query);

    result.when(
      success: (centers) => emit(WorkshopsLoaded(
        centers: centers,
        activeSearchQuery: query ?? '',
      )),
      error: (failure) => emit(WorkshopsError(failure.message)),
    );
  }

  void filterCenters(String query) {
    fetchServiceCenters(query: query);
  }
}
