package com.rex9.atomicos

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CalendarContract
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import java.util.TimeZone

/**
 * Minimal bridge to the DEVICE calendar provider (CalendarContract).
 *
 * Meetings are written straight into the user's own calendar through the
 * provider - no "save the event" hand-off in a second app - so they show up
 * in the built-in calendar apps automatically.
 *
 * Also hosts the live-sync controls: the calendar-change observer
 * (CalendarWatcher) and the periodic background sync (CalendarSyncWorker).
 */
object CalendarBridge {
    const val CHANNEL = "atomicos/calendar"
    const val PERMISSION_REQUEST_CODE = 8412

    val PERMISSIONS = arrayOf(
        android.Manifest.permission.READ_CALENDAR,
        android.Manifest.permission.WRITE_CALENDAR,
    )

    fun handle(context: Context, call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "hasPermissions" -> result.success(hasPermissions(context))
                "listCalendars" -> result.success(listCalendars(context))
                "createOrUpdateEvent" -> result.success(upsertEvent(context, call))
                "deleteEvent" -> result.success(deleteEvent(context, call))
                "listUpcomingEvents" -> result.success(listUpcomingEvents(context, call))
                "startWatching" -> {
                    CalendarWatcher.start(context)
                    result.success(true)
                }
                "stopWatching" -> {
                    CalendarWatcher.stop(context)
                    result.success(true)
                }
                "scheduleBackgroundSync" -> {
                    CalendarSyncWorker.schedule(context)
                    result.success(true)
                }
                "cancelBackgroundSync" -> {
                    CalendarSyncWorker.cancel(context)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        } catch (error: SecurityException) {
            result.error("permission_denied", error.message, null)
        } catch (error: Exception) {
            result.error("calendar_error", error.message, null)
        }
    }

    fun hasPermissions(context: Context): Boolean = PERMISSIONS.all {
        ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED
    }

    private fun listCalendars(context: Context): List<Map<String, Any?>> {
        val calendars = mutableListOf<Map<String, Any?>>()
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
        )
        context.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            null,
            null,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val accessLevel = cursor.getInt(3)
                calendars.add(
                    mapOf(
                        "id" to cursor.getString(0),
                        "name" to (cursor.getString(1) ?: ""),
                        "accountName" to (cursor.getString(2) ?: ""),
                        "isReadOnly" to
                            (accessLevel < CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR),
                    ),
                )
            }
        }
        return calendars
    }

    /**
     * Returns visible calendar IDs for reading events, excluding Google
     * holiday and contact/birthday feed calendars.
     */
    private fun readableMeetingCalendarIds(context: Context): List<String> {
        val ids = mutableListOf<String>()
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.OWNER_ACCOUNT,
        )
        val selection = CalendarContract.Calendars.VISIBLE + " = 1"

        context.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            selection,
            null,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getString(0) ?: continue
                val accountName = (cursor.getString(1) ?: "").lowercase()
                val ownerAccount = (cursor.getString(2) ?: "").lowercase()
                val isHolidayOrContactsFeed =
                    accountName.contains("#holiday@group.v.calendar.google.com") ||
                        ownerAccount.contains("#holiday@group.v.calendar.google.com") ||
                        accountName.contains("#contacts@group.v.calendar.google.com") ||
                        ownerAccount.contains("#contacts@group.v.calendar.google.com")
                if (!isHolidayOrContactsFeed) {
                    ids.add(id)
                }
            }
        }
        return ids
    }

    /**
     * Reads upcoming non-declined events from visible user/shared calendars
     * between two instants. Cancelled, holiday, and birthday feeds are excluded.
     */
    private fun listUpcomingEvents(context: Context, call: MethodCall): List<Map<String, Any?>> {
        val startMillis =
            call.argument<Number>("startMillis")?.toLong() ?: System.currentTimeMillis()
        val endMillis =
            call.argument<Number>("endMillis")?.toLong()
                ?: (startMillis + 7L * 24L * 60L * 60L * 1000L)

        val allowedCalendarIds = readableMeetingCalendarIds(context)
        if (allowedCalendarIds.isEmpty()) return emptyList()

        val events = mutableListOf<MutableMap<String, Any?>>()
        val eventIds = mutableListOf<Long>()
        val projection = arrayOf(
            CalendarContract.Instances.EVENT_ID,
            CalendarContract.Instances.CALENDAR_ID,
            CalendarContract.Instances.TITLE,
            CalendarContract.Instances.BEGIN,
            CalendarContract.Instances.END,
            CalendarContract.Instances.ALL_DAY,
            CalendarContract.Instances.SELF_ATTENDEE_STATUS,
        )
        // Android CalendarContract stores all-day bounds at UTC midnight; pad
        // the instance query window so local-day events are never clipped in
        // non-UTC timezones.
        val tzBufferMillis = 14L * 60L * 60L * 1000L
        val builder = CalendarContract.Instances.CONTENT_URI.buildUpon()
        ContentUris.appendId(builder, (startMillis - tzBufferMillis).coerceAtLeast(0L))
        ContentUris.appendId(builder, endMillis + tzBufferMillis)

        val placeholders = allowedCalendarIds.joinToString(",") { "?" }
        val selection =
            CalendarContract.Instances.STATUS + " != " + CalendarContract.Events.STATUS_CANCELED +
                " AND " + CalendarContract.Instances.CALENDAR_ID + " IN (" + placeholders + ")"

        context.contentResolver.query(
            builder.build(),
            projection,
            selection,
            allowedCalendarIds.toTypedArray(),
            CalendarContract.Instances.BEGIN + " ASC",
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val selfAttendeeStatus = cursor.getInt(6)
                if (selfAttendeeStatus == CalendarContract.Attendees.ATTENDEE_STATUS_DECLINED) {
                    continue
                }
                val rawEventId = cursor.getString(0) ?: continue
                val isAllDay = cursor.getInt(5) == 1
                var rowStart = cursor.getLong(3)
                var rowEnd = cursor.getLong(4)
                if (isAllDay) {
                    rowStart = utcMidnightToLocalMidnight(rowStart)
                    rowEnd = utcMidnightToLocalMidnight(rowEnd)
                    if (rowEnd <= rowStart) {
                        val localEnd = Calendar.getInstance().apply {
                            timeInMillis = rowStart
                            add(Calendar.DAY_OF_MONTH, 1)
                        }
                        rowEnd = localEnd.timeInMillis
                    }
                }
                if (rowEnd <= startMillis || rowStart >= endMillis) {
                    continue
                }
                val numericEventId = rawEventId.toLongOrNull()
                if (numericEventId != null && !eventIds.contains(numericEventId)) {
                    eventIds.add(numericEventId)
                }
                events.add(
                    mutableMapOf(
                        "eventId" to rawEventId,
                        "calendarId" to cursor.getString(1),
                        "title" to (cursor.getString(2) ?: ""),
                        "startMillis" to rowStart,
                        "endMillis" to rowEnd,
                        "allDay" to isAllDay,
                    ),
                )
            }
        }

        val contactsByEvent = queryContacts(context, eventIds)
        for (event in events) {
            val idKey = event["eventId"]?.toString()?.toLongOrNull()
            event["contacts"] = if (idKey != null) {
                contactsByEvent[idKey] ?: emptyList<Map<String, Any>>()
            } else {
                emptyList<Map<String, Any>>()
            }
        }
        events.sortBy { (it["startMillis"] as? Long) ?: 0L }
        return events
    }

    private fun utcMidnightToLocalMidnight(utcMillis: Long): Long {
        val utc = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            timeInMillis = utcMillis
        }
        val local = Calendar.getInstance().apply {
            clear()
            set(utc.get(Calendar.YEAR), utc.get(Calendar.MONTH), utc.get(Calendar.DAY_OF_MONTH))
        }
        return local.timeInMillis
    }

    private fun queryContacts(
        context: Context,
        eventIds: List<Long>,
    ): Map<Long, List<Map<String, Any>>> {
        if (eventIds.isEmpty()) return emptyMap()

        val result = mutableMapOf<Long, MutableList<Map<String, Any>>>()
        val projection = arrayOf(
            CalendarContract.Attendees.EVENT_ID,
            CalendarContract.Attendees.ATTENDEE_NAME,
            CalendarContract.Attendees.ATTENDEE_EMAIL,
            CalendarContract.Attendees.ATTENDEE_STATUS,
            CalendarContract.Attendees.ATTENDEE_TYPE,
        )
        val placeholders = eventIds.joinToString(",") { "?" }
        val selection = CalendarContract.Attendees.EVENT_ID + " IN (" + placeholders + ")"
        val selectionArgs = eventIds.map { it.toString() }.toTypedArray()

        try {
            context.contentResolver.query(
                CalendarContract.Attendees.CONTENT_URI,
                projection,
                selection,
                selectionArgs,
                null,
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    val attendeeType = cursor.getInt(4)
                    if (attendeeType == CalendarContract.Attendees.TYPE_RESOURCE) {
                        continue
                    }
                    val email = (cursor.getString(2) ?: "").trim().lowercase()
                    if (email.isEmpty() || !email.contains("@")) {
                        continue
                    }
                    val eventId = cursor.getLong(0)
                    val name = (cursor.getString(1) ?: "").trim()
                    val status = when (cursor.getInt(3)) {
                        CalendarContract.Attendees.ATTENDEE_STATUS_ACCEPTED -> "accepted"
                        CalendarContract.Attendees.ATTENDEE_STATUS_TENTATIVE -> "tentative"
                        CalendarContract.Attendees.ATTENDEE_STATUS_DECLINED -> "declined"
                        else -> "needs_action"
                    }
                    val list = result.getOrPut(eventId) { mutableListOf() }
                    list.add(
                        mapOf(
                            "email" to email,
                            "name" to name,
                            "rsvp_status" to status,
                            "is_current_user" to false,
                        ),
                    )
                }
            }
        } catch (ignored: Exception) {
            // Returning partial or empty participants is safer than failing calendar reads.
        }
        return result
    }

    private fun upsertEvent(context: Context, call: MethodCall): String? {
        val calendarId = call.argument<String>("calendarId") ?: return null
        val eventId = call.argument<String>("eventId")
        val title = call.argument<String>("title") ?: "AtomicOS meeting"
        val description = call.argument<String>("description")
        val startMillis = call.argument<Number>("startMillis")?.toLong() ?: return null
        val endMillis = call.argument<Number>("endMillis")?.toLong() ?: return null
        val reminderMinutes = call.argument<Number>("reminderMinutes")?.toInt()

        val values = ContentValues().apply {
            put(CalendarContract.Events.CALENDAR_ID, calendarId.toLong())
            put(CalendarContract.Events.TITLE, title)
            put(CalendarContract.Events.DTSTART, startMillis)
            put(CalendarContract.Events.DTEND, endMillis)
            put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
            if (!description.isNullOrEmpty()) {
                put(CalendarContract.Events.DESCRIPTION, description)
            }
        }

        if (!eventId.isNullOrEmpty()) {
            val uri = ContentUris.withAppendedId(
                CalendarContract.Events.CONTENT_URI,
                eventId.toLong(),
            )
            if (context.contentResolver.update(uri, values, null, null) > 0) {
                return eventId
            }
            // The event was deleted in the calendar app - fall through and
            // create a fresh one so the meeting is never silently lost.
        }

        val newUri = context.contentResolver
            .insert(CalendarContract.Events.CONTENT_URI, values) ?: return null
        val newId = newUri.lastPathSegment ?: return null
        if (reminderMinutes != null && reminderMinutes >= 0) {
            try {
                context.contentResolver.insert(
                    CalendarContract.Reminders.CONTENT_URI,
                    ContentValues().apply {
                        put(CalendarContract.Reminders.EVENT_ID, newId.toLong())
                        put(CalendarContract.Reminders.MINUTES, reminderMinutes)
                        put(
                            CalendarContract.Reminders.METHOD,
                            CalendarContract.Reminders.METHOD_ALERT,
                        )
                    },
                )
            } catch (ignored: Exception) {
                // A reminder is a nicety - never fail the sync over it.
            }
        }
        return newId
    }

    private fun deleteEvent(context: Context, call: MethodCall): Boolean {
        val eventId = call.argument<String>("eventId") ?: return false
        val uri = ContentUris.withAppendedId(
            CalendarContract.Events.CONTENT_URI,
            eventId.toLong(),
        )
        return context.contentResolver.delete(uri, null, null) > 0
    }
}
