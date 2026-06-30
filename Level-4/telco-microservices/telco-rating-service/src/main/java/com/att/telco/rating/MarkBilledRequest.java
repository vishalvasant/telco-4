package com.att.telco.rating;

import java.util.List;

public record MarkBilledRequest(List<Long> ids) {}
