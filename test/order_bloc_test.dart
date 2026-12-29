import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tailorhouse/src/application/application.dart';
import 'package:tailorhouse/src/domain/enums/garment_status.dart';
import 'package:tailorhouse/src/features/orders/presentation/bloc/order_bloc.dart';

class _Create extends Mock implements CreateOrderUseCase {}

class _Details extends Mock implements GetOrderDetailsUseCase {}

class _ByStatus extends Mock implements GetOrdersByStatusUseCase {}

class _Search extends Mock implements SearchOrdersUseCase {}

class _Transition extends Mock implements TransitionWorkflowUseCase {}

class _Item extends Mock implements OrderListItem {}

void main() {
  late _Details details;
  late _ByStatus byStatus;
  late _Search search;
  late _Item item;

  setUpAll(() {
    registerFallbackValue(GetOrderDetailsInput.byId('1'));
    registerFallbackValue(const SearchOrdersInput(shopId: 's', query: 'q'));
    registerFallbackValue(const GetOrdersByStatusInput(shopId: 's'));
  });

  setUp(() {
    details = _Details();
    byStatus = _ByStatus();
    search = _Search();
    item = _Item();
    when(() => item.id).thenReturn('1');
    // The detail lookup is asynchronous, which is what exposed the bug.
    when(() => details.execute(any())).thenAnswer((_) async => Result.failure(
        StorageFailure(message: 'x', arabicMessage: 'x')));
  });

  OrderBloc build() => OrderBloc(
        createOrderUseCase: _Create(),
        getOrderDetailsUseCase: details,
        getOrdersByStatusUseCase: byStatus,
        searchOrdersUseCase: search,
        transitionWorkflowUseCase: _Transition(),
      );

  test('search ends in OrdersLoaded', () async {
    when(() => search.execute(any())).thenAnswer((_) async => Result.success(
        SearchOrdersOutput(orders: [item], totalCount: 1, searchQuery: 'q')));
    final bloc = build();
    final states = expectLater(bloc.stream,
        emitsInOrder([isA<OrderLoading>(), isA<OrdersLoaded>()]));
    bloc.add(const SearchOrdersEvent(shopId: 's', query: 'q'));
    await states;
    await bloc.close();
  });

  test('status filter ends in OrdersLoaded', () async {
    when(() => byStatus.execute(any())).thenAnswer((_) async => Result.success(
        GetOrdersByStatusOutput(
            orders: [item],
            statusCounts: const {},
            totalCount: 1,
            overdueCount: 0)));
    final bloc = build();
    final states = expectLater(bloc.stream,
        emitsInOrder([isA<OrderLoading>(), isA<OrdersLoaded>()]));
    bloc.add(GetOrdersByStatusEvent(
        shopId: 's', status: GarmentStatus.values.first));
    await states;
    await bloc.close();
  });
}
