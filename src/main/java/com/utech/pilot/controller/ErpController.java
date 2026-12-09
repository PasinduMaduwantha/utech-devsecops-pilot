package com.utech.pilot.controller;

import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.util.Map;

@RestController
@RequestMapping("/api/erp")
public class ErpController {

    @GetMapping("/status")
    public Map<String, Object> getErpStatus(Authentication auth) {
        return Map.of(
                "service", "utech-erp-pilot",
                "user", auth.getName(),
                "roles", auth.getAuthorities().stream().map(Object::toString).toList(),
                "timestamp", Instant.now().toString()
        );
    }

    @PostMapping("/orders")
    public Map<String, Object> createWorkOrder(@RequestBody Map<String, Object> payload, Authentication auth) {
        return Map.of(
                "status", "CREATED",
                "createdBy", auth.getName(),
                "order", payload
        );
    }
}
