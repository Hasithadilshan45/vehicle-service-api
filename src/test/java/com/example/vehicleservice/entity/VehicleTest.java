package com.example.vehicleservice.entity;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;

class VehicleTest {

    @Test
    void gettersAndSetters_roundTripValues() {
        LocalDate serviceDate = LocalDate.of(2026, 11, 10);

        Vehicle vehicle = new Vehicle();
        vehicle.setId(7L);
        vehicle.setVehicleNumber("CAB-7777");
        vehicle.setVehicleType("Van");
        vehicle.setServiceDate(serviceDate);
        vehicle.setMileage(120000);
        vehicle.setServiceType("Brake Repair");
        vehicle.setCost(new BigDecimal("18250.50"));
        vehicle.setDescription("Front brake pads replaced");

        assertEquals(7L, vehicle.getId());
        assertEquals("CAB-7777", vehicle.getVehicleNumber());
        assertEquals("Van", vehicle.getVehicleType());
        assertEquals(serviceDate, vehicle.getServiceDate());
        assertEquals(120000, vehicle.getMileage());
        assertEquals("Brake Repair", vehicle.getServiceType());
        assertEquals(new BigDecimal("18250.50"), vehicle.getCost());
        assertEquals("Front brake pads replaced", vehicle.getDescription());
    }
}
