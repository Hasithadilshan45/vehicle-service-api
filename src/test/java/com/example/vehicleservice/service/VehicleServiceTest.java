package com.example.vehicleservice.service;

import com.example.vehicleservice.entity.Vehicle;
import com.example.vehicleservice.repository.VehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class VehicleServiceTest {

    @Mock
    private VehicleRepository vehicleRepository;

    @InjectMocks
    private VehicleService vehicleService;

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
    void createVehicle_savesAndReturnsVehicle() {
        when(vehicleRepository.save(vehicle)).thenReturn(vehicle);

        Vehicle result = vehicleService.createVehicle(vehicle);

        assertNotNull(result);
        assertEquals("CAB-1234", result.getVehicleNumber());
        verify(vehicleRepository, times(1)).save(vehicle);
    }

    @Test
    void getAllVehicles_returnsList() {
        when(vehicleRepository.findAll()).thenReturn(List.of(vehicle));

        List<Vehicle> result = vehicleService.getAllVehicles();

        assertEquals(1, result.size());
        verify(vehicleRepository).findAll();
    }

    @Test
    void getVehicleById_returnsVehicleWhenFound() {
        when(vehicleRepository.findById(1L)).thenReturn(Optional.of(vehicle));

        Vehicle result = vehicleService.getVehicleById(1L);

        assertEquals(1L, result.getId());
    }

    @Test
    void getVehicleById_throwsNotFoundWhenMissing() {
        when(vehicleRepository.findById(99L)).thenReturn(Optional.empty());

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> vehicleService.getVehicleById(99L));

        assertEquals(HttpStatus.NOT_FOUND, ex.getStatusCode());
        assertTrue(ex.getReason().contains("99"));
    }

    @Test
    void updateVehicle_copiesFieldsAndSaves() {
        Vehicle updated = new Vehicle();
        updated.setVehicleNumber("CAB-9999");
        updated.setVehicleType("Van");
        updated.setServiceDate(LocalDate.now());
        updated.setMileage(90000);
        updated.setServiceType("Oil Change");
        updated.setCost(new BigDecimal("5000.00"));
        updated.setDescription("Updated");

        when(vehicleRepository.findById(1L)).thenReturn(Optional.of(vehicle));
        when(vehicleRepository.save(any(Vehicle.class))).thenAnswer(inv -> inv.getArgument(0));

        Vehicle result = vehicleService.updateVehicle(1L, updated);

        assertEquals("CAB-9999", result.getVehicleNumber());
        assertEquals("Van", result.getVehicleType());
        assertEquals(90000, result.getMileage());
        verify(vehicleRepository).save(vehicle);
    }

    @Test
    void deleteVehicle_removesEntity() {
        when(vehicleRepository.findById(1L)).thenReturn(Optional.of(vehicle));

        vehicleService.deleteVehicle(1L);

        verify(vehicleRepository).delete(vehicle);
    }
}
