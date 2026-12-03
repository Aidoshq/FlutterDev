import 'package:flutter/material.dart';

class CityFilter extends StatelessWidget {
  final List<String> cities;
  final String? selectedCity;
  final ValueChanged<String?> onChanged;

  const CityFilter({
    super.key,
    required this.cities,
    required this.selectedCity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedCity ?? '',
      decoration: const InputDecoration(
        labelText: 'City filter',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem(value: '', child: Text('All cities')),
        ...cities.map(
          (city) => DropdownMenuItem(value: city, child: Text(city)),
        ),
      ],
      onChanged: (value) {
        onChanged(value == '' ? null : value);
      },
    );
  }
}
