package com.utech.pilot.model;

public record AuthResponse(String token, String tokenType, long expiresInMs) {}
