//
//  ContentView.swift
//  MapsApp
//
//  Created by Tvesha Kumar on 26/10/2026.
//

import SwiftUI
import MapKit

struct ContentView: View {
    @State private var searchText: String = ""
    @State private var mapItem: MKMapItem? = nil
    @State private var fullAddress: String = ""
    
    @State private var showAlert: Bool = false
    @State private var errorMessage: String = ""

    @State private var position: MapCameraPosition = .automatic
    
    var body: some View {
        VStack(spacing: 0) {
            // Form Section
            Form {
                Section("Place") {
                    TextField("Where do you want to search?", text: $searchText)
                    
                    Button(action: {
                        Task {
                            await searchPlace()
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Search")
                            Spacer()
                        }
                    }
                }
                
                Section("Address") {
                    Text(fullAddress)
                }
                
                Section("Open in") {
                    // 1. Open in Apple Maps
                    Button(action: {
                        if let m = mapItem {
                            m.openInMaps(launchOptions: nil)
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Maps app")
                            Spacer()
                        }
                    }
                    .disabled(mapItem == nil)
                    
                    // 2. Open in Google Maps (Web)
                    if let mapItem = mapItem {
                        let lat = mapItem.location.coordinate.latitude
                        let long = mapItem.location.coordinate.longitude
                        
                        Link(destination: URL(string: "https://www.google.com/maps/search/?api=1&query=\(lat),\(long)")!) {
                            HStack {
                                Spacer()
                                Text("Google Maps")
                                Spacer()
                            }
                        }
                    } else {
                        HStack {
                            Spacer()
                            Text("Google Maps")
                                .foregroundColor(.gray)
                            Spacer()
                        }
                    }
                    
                    // 3. Open in Google Maps App
                    Button(action: {
                        if let mapItem = mapItem {
                            let lat = mapItem.location.coordinate.latitude
                            let long = mapItem.location.coordinate.longitude
                            let url = URL(string: "comgooglemaps://?center=\(lat),\(long)&zoom=17&views=standard")
                            
                            if let url = url, UIApplication.shared.canOpenURL(url) {
                                UIApplication.shared.open(url)
                            } else {
                                errorMessage = "Cannot use comgooglemaps://"
                                showAlert = true
                            }
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Google Maps app")
                            Spacer()
                        }
                    }
                    .disabled(mapItem == nil)
                }
            } // <-- Added missing brace for Form
            .frame(height: 380)
            
            // Embedded Map View (p48)
            Map(position: $position) {
                if let mapItem = mapItem {
                    Marker(item: mapItem)
                }
            }
            .mapStyle(.standard(elevation: .realistic))
        }
        .alert(errorMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    // Using MKGeocodingRequest Page 23
    func searchPlace() async {
        guard !searchText.isEmpty else { return }
        
        // 1. The initializer returns an Optional, so we unwrap it
        if let request = MKGeocodingRequest(addressString: searchText) {
            do {
                // 2. Access mapItems (plural)
                let mapItems = try await request.mapItems
                
                // 3. Get the first item
                if let item = mapItems.first {
                    self.mapItem = item
                    
                    // Move the map camera
                    self.position = .region(MKCoordinateRegion(
                        center: item.location.coordinate,
                        latitudinalMeters: 500,
                        longitudinalMeters: 500
                    ))
                    
                    // Use the new iOS 26 address API
                    if let address = item.address {
                        self.fullAddress = address.fullAddress
                    } else {
                        self.fullAddress = "Address not available"
                    }
                } else {
                    errorMessage = "No results found."
                    showAlert = true
                }
            } catch {
                errorMessage = "Error geocoding location: \(error.localizedDescription)"
                showAlert = true
            }
        }
    }
}
