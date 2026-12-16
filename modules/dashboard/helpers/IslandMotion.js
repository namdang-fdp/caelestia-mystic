.pragma library

function position(travel, width, atStart, atEnd) {
    const edge = travel > 0 ? atStart : atEnd;
    const limit = width * (edge ? 0.14 : 0.56);
    return limit > 0 ? travel / (1 + Math.abs(travel) / limit) : 0;
}

function destination(travel, velocity, width) {
    if (Math.abs(travel) < 20 || width <= 0) return 0;
    const direction = Math.sign(travel);
    const projected = travel + (Math.sign(velocity) === direction ? velocity * 110 : 0);
    return Math.abs(projected) >= Math.min(108, width * 0.26) ? -direction : 0;
}
