# Player reports

In the Supabase dashboard, open **SQL Editor** for the Guess Party project and save each block below as its own query. Run them as the project owner. Replace the sample ID with the ID from the report list, keeping the quotes. Keep report details and IDs private.

## See open reports

Read the reason and any saved message before deciding what to do. The reporter count shows how many different accounts have open reports about the same player. Review the evidence before taking action.

```sql
select id as report_id, reported_id, reported_name, category,
       message_text, legacy_reason, open_reporter_count, created_at
from private.open_player_reports
order by created_at desc, id desc;
```

## Suspend for seven days

Use the `reported_id` and replace the sample reason with a short note for your records. The player can finish an active game and still play Shared-Device Mode. The restriction expires on its own.

```sql
select private.suspend_account(
  '00000000-0000-0000-0000-000000000000',
  now() + interval '7 days',
  'Reason for the suspension'
);
```

## Lift a suspension

Use the `reported_id` from the report you reviewed.

```sql
select private.lift_suspension('00000000-0000-0000-0000-000000000000');
```

## Close a report

Use the `report_id`. Choose `actioned` if you took action, `dismissed` if you decided to dismiss it, or `reviewed` if you finished reviewing it without taking action. Closing removes it from the open list.

```sql
select private.close_report('00000000-0000-0000-0000-000000000000', 'dismissed');
```

## Clear old records

New reports clear up to 200 reports older than 90 days. Run this saved query if you need to clear all reports past that age and remove expired suspensions.

```sql
select private.purge_moderation_data();
```
