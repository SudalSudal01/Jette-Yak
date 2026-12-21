package com.app.service;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Map;
import java.util.Set;
import com.app.dto.ScheduleAddDTO;

/** Fixed inputs for the isolated demonstration; never accept visitor-authored health data. */
public final class PortfolioFixtures {
    private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
    private static final Map<String, String> NAMES = Map.of("DEMO001", "예시약 파랑", "DEMO002", "예시약 노랑");
    private static final Map<String, String> TIMES = Map.of("DEMO001", "08:00", "DEMO002", "20:00");
    private static final Set<String> QUERIES = Set.of("예시약", "예시약 파랑", "예시약 노랑");

    private PortfolioFixtures() {}

    public static boolean enabled() { return "true".equals(System.getenv("JETTE_PORTFOLIO_DEMO")); }
    public static boolean allowedSearch(String q) { return q != null && QUERIES.contains(q); }
    public static boolean allowedMedication(String id) { return id != null && NAMES.containsKey(id); }
    public static String today() { return LocalDate.now(SEOUL).toString(); }

    public static boolean validTime(String value) {
        return value != null && value.matches("([01][0-9]|2[0-3]):[0-5][0-9]");
    }

    public static boolean configureSchedule(ScheduleAddDTO dto) {
        if (!"regular".equals(dto.getType()) || !allowedMedication(dto.getMedicationId())
                || !today().equals(dto.getScheduledDate())
                || dto.getScheduleId() != null || dto.getPrescriptionId() != null
                || dto.getRoutineId() != null || dto.getCabinetId() != null) return false;
        dto.setName(NAMES.get(dto.getMedicationId()));
        if (!validTime(dto.getScheduledTime())) dto.setScheduledTime(TIMES.get(dto.getMedicationId()));
        dto.setWeekdayTime(null);
        dto.setWeekendTime(null);
        dto.setRepeatDays(1);
        dto.setAlarmEnabled(0);
        return true;
    }
}
