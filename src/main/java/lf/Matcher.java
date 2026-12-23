package lf;

import java.util.*;

/** Explainable matching score: category 25, item name 30, description 25, location 20. */
public final class Matcher {
    public static final int THRESHOLD = 45;
    private static final Set<String> STOP = Set.of(
        "with", "the", "and", "has", "for", "from", "this", "that", "was", "were", "its", "item", "one", "my", "our"
    );
    private static final List<Set<String>> NEAR = List.of(
        Set.of("Library", "Reading Room"), Set.of("Canteen", "Food Court"),
        Set.of("Computer Lab", "Lecture Hall"), Set.of("Sports Ground", "Gym"),
        Set.of("Main Gate", "Parking")
    );

    private static Set<String> tokens(Object value) {
        Set<String> out = new HashSet<>();
        if (value == null) return out;
        for (String word : value.toString().toLowerCase(Locale.ROOT).split("[^a-z0-9]+")) {
            if (word.length() > 2 && !STOP.contains(word)) out.add(word);
        }
        return out;
    }

    private static int similarity(Set<String> a, Set<String> b, int maximum) {
        if (a.isEmpty() || b.isEmpty()) return 0;
        Set<String> intersection = new HashSet<>(a);
        intersection.retainAll(b);
        Set<String> union = new HashSet<>(a);
        union.addAll(b);
        return Math.round(maximum * (float) intersection.size() / union.size());
    }

    /** Returns 0 when the category or chronology makes a pair impossible. */
    public static int score(Map<String, Object> lost, Map<String, Object> found) {
        if (!Objects.equals(lost.get("category"), found.get("category"))) return 0;
        // A found report should not predate the reported loss event.
        if (found.get("event_date").toString().compareTo(lost.get("event_date").toString()) < 0) return 0;

        int category = 25;
        int name = similarity(tokens(lost.get("item_name")), tokens(found.get("item_name")), 30);
        int description = similarity(tokens(lost.get("description")), tokens(found.get("description")), 25);
        String x = String.valueOf(lost.get("location"));
        String y = String.valueOf(found.get("location"));
        int location = x.equalsIgnoreCase(y) ? 20
            : NEAR.stream().anyMatch(n -> n.stream().anyMatch(p -> p.equalsIgnoreCase(x))
                && n.stream().anyMatch(p -> p.equalsIgnoreCase(y))) ? 12 : 0;
        return category + name + description + location;
    }
}
