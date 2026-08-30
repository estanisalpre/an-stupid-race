class_name PartCategories
extends RefCounted
## Single source of truth for part category names. Mirrors the folder names
## under assets/models/parts/, data/parts/ and prefabs/parts/ (see
## ASSET_PIPELINE.md). Nothing else in the codebase should spell these
## strings out by hand.

const BASE := "base"
const WHEELS := "wheels"
const STEERING := "steering"
const SEATS := "seats"
const ENGINES := "engines"
const PROPULSION := "propulsion"
const BRAKES := "brakes"
const BODIES := "bodies"
const SUSPENSION := "suspension"
const ACCESSORIES := "accessories"

## Categories that must be present for a vehicle to be buildable at all.
const MANDATORY: Array[String] = [BASE, WHEELS, STEERING, SEATS, ENGINES, PROPULSION, BRAKES]

## Categories that change behavior/look but aren't required to build.
const SECONDARY: Array[String] = [BODIES, SUSPENSION, ACCESSORIES]

## All categories, mandatory first.
const ALL: Array[String] = [BASE, WHEELS, STEERING, SEATS, ENGINES, PROPULSION, BRAKES, BODIES, SUSPENSION, ACCESSORIES]
