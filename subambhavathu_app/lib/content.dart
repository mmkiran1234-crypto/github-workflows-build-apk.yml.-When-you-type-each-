import 'package:flutter/material.dart';

// SAMPLE LIST ITEMS - replace with the exact names from your website.
class Category {
  final String title;
  final IconData icon;
  final List<String> items;
  const Category(this.title, this.icon, this.items);
}

const categories = <Category>[
  Category('Pooja', Icons.spa, [
    'Satyanarayana Pooja', 'Ganapathi Pooja', 'Lakshmi Pooja',
    'Navagraha Pooja', 'Rudrabhishekam', 'Sundarakanda Parayanam',
  ]),
  Category('Vrathams', Icons.event_available, [
    'Varalakshmi Vratham', 'Ekadashi Vratham', 'Karthika Masa Vratham',
    'Ananta Padmanabha Vratham', 'Sankashti Chaturthi',
  ]),
  Category('Homam', Icons.local_fire_department, [
    'Ganapathi Homam', 'Sudarshana Homam', 'Navagraha Homam',
    'Mrityunjaya Homam', 'Chandi Homam',
  ]),
  Category('Ceremony', Icons.celebration, [
    'Gruhapravesham', 'Upanayanam', 'Marriage', 'Namakaranam',
    'Annaprasana', 'Seemantham',
  ]),
  Category('Ancestor Rituals', Icons.family_restroom, [
    'Pitru Tarpanam', 'Shraddham', 'Mahalaya Paksham', 'Pinda Pradanam',
  ]),
];

// Must match the "Service category" list on your website's registration form.
const relatedCategories = <String>[
  'Vaastu Consultation', 'Horoscope Matching', 'Astrology',
  'Pooja Samagri', 'Catering', 'Decoration', 'Photography', 'Other',
];

final serviceOptions = <String>[
  ...categories.map((c) => c.title),
  'Related Services',
  'Other',
];
