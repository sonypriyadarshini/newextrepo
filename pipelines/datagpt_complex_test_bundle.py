from prophecy_pipeline_sdk.graph import *
from prophecy_pipeline_sdk.properties import *
Schedules = [Schedule(
               Name = "daily_0200_utc",
               versionMode = "latest",
               cron = "0 0 2 * * ? *",
               timezone = "UTC",
               concurrencyPolicy = "queue"
             )]
args = PipelineArgs(label = "datagpt_complex_test_bundle", version = 1, auto_layout = False, schedules = Schedules)

with Pipeline(args) as pipeline:
    customer_events_json = Process(
        name = "customer_events_json",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.JSONReadFormat(
            schema = "external_sources/datagpt_complex_test_bundle/customer_events_json.yml"
          ),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/customer_events.json"
          )
        ),
        input_ports = None
    )
    customers_csv = Process(
        name = "customers_csv",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.CsvReadFormat(
            schema = "external_sources/datagpt_complex_test_bundle/customers_csv.yml"
          ),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/customer_master.csv"
          )
        ),
        input_ports = None
    )
    datagpt_complex_test_bundle__customer_activity = Process(
        name = "datagpt_complex_test_bundle__customer_activity",
        properties = ModelTransform(modelName = "datagpt_complex_test_bundle__customer_activity"),
        input_ports = ["in_0", "in_1"]
    )
    datagpt_complex_test_bundle__orders_enriched = Process(
        name = "datagpt_complex_test_bundle__orders_enriched",
        properties = ModelTransform(modelName = "datagpt_complex_test_bundle__orders_enriched"),
        input_ports = ["in_0", "in_1", "in_2", "in_3"]
    )
    datagpt_complex_test_bundle__target_attainment = Process(
        name = "datagpt_complex_test_bundle__target_attainment",
        properties = ModelTransform(modelName = "datagpt_complex_test_bundle__target_attainment"),
        input_ports = ["in_0", "in_1"]
    )
    monthly_targets_csv = Process(
        name = "monthly_targets_csv",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.CsvReadFormat(
            schema = "external_sources/datagpt_complex_test_bundle/monthly_targets_csv.yml"
          ),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/monthly_targets.csv"
          )
        ),
        input_ports = None
    )
    order_customer_map_csv = Process(
        name = "order_customer_map_csv",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.CsvReadFormat(
            schema = "external_sources/datagpt_complex_test_bundle/order_customer_map_csv.yml"
          ),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/order_customer_map.csv"
          )
        ),
        input_ports = None
    )
    orders_csv = Process(
        name = "orders_csv",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.CsvReadFormat(schema = "external_sources/datagpt_complex_test_bundle/orders_csv.yml"),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/complex_orders.csv"
          )
        ),
        input_ports = None
    )
    products_csv = Process(
        name = "products_csv",
        properties = ProphecyFileSystemSource(
          connector = "ProphecyFileSystem",
          format = ProphecyFileSystemSource.CsvReadFormat(
            schema = "external_sources/datagpt_complex_test_bundle/products_csv.yml"
          ),
          properties = ProphecyFileSystemSource.S3SourceInternal(
            fileOperationProperties = ProphecyFileSystemSource.SourceFileOperation(includeFileNameColumn = False),
            filePath = "/users/sony@prophecy.io/user-uploads/datagpt_complex_test_bundle/product_master.csv"
          )
        ),
        input_ports = None
    )
    (
        datagpt_complex_test_bundle__orders_enriched._out(0)
        >> [datagpt_complex_test_bundle__target_attainment._in(1),
              datagpt_complex_test_bundle__customer_activity._in(1)]
    )
    order_customer_map_csv >> datagpt_complex_test_bundle__orders_enriched._in(1)
    customers_csv >> datagpt_complex_test_bundle__orders_enriched._in(3)
    orders_csv >> datagpt_complex_test_bundle__orders_enriched._in(0)
    monthly_targets_csv >> datagpt_complex_test_bundle__target_attainment._in(0)
    customer_events_json >> datagpt_complex_test_bundle__customer_activity._in(0)
    products_csv >> datagpt_complex_test_bundle__orders_enriched._in(2)
