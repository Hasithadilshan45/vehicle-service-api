package com.example.vehicleservice.controller;

import com.example.vehicleservice.entity.Vehicle;
import com.example.vehicleservice.service.VehicleService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class VehicleControllerTest {

    @Mock
    private VehicleService vehicleService;

    @InjectMocks
    private VehicleController vehicleController;

    private Vehicle vehicle;

    @BeforeEach
    void setUp() {
        vehicle = new Vehicle();
        vehicle.setId(1L);
        vehicle.setVehicleNumber("CAB-1234");
        vehicle.setVehicleType("Car");
        vehicle.setServiceDate(LocalDate.now());
        vehicle.setMileage(45000);
        vehicle.setServiceType("Full Service");
        vehicle.setCost(new BigDecimal("12500.00"));
        vehicle.setDescription("Demo");
    }

    @Test
    void createVehicle_delegatesToService() {
        when(vehicleService.createVehicle(vehicle)).thenReturn(vehicle);

        Vehicle result = vehicleController.createVehicle(vehicle);

        assertEquals(vehicle, result);
        verify(vehicleService).createVehicle(vehicle);
    }

    @Test
    void getAllVehicles_delegatesToService() {
        when(vehicleService.getAllVehicles()).thenReturn(List.of(vehicle));

        List<Vehicle> result = vehicleController.getAllVehicles();

        assertEquals(1, result.size());
        verify(vehicleService).getAllVehicles();
    }

    @Test
    void getVehicleById_delegatesToService() {
        when(vehicleService.getVehicleById(1L)).thenReturn(vehicle);

        Vehicle result = vehicleController.getVehicleById(1L);

        assertEquals(1L, result.getId());
        verify(vehicleService).getVehicleById(1L);
    }

    @Test
    void updateVehicle_delegatesToService() {
        when(vehicleService.updateVehicle(1L, vehicle)).thenReturn(vehicle);

        Vehicle result = vehicleController.updateVehicle(1L, vehicle);

        assertEquals(vehicle, result);
        verify(vehicleService).updateVehicle(1L, vehicle);
    }

    @Test
    void deleteVehicle_delegatesToService() {
        vehicleController.deleteVehicle(1L);

        verify(vehicleService).deleteVehicle(1L);
    }
}
