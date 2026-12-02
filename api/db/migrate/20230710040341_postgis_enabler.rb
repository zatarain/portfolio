# frozen_string_literal: true

class PostgisEnabler < ActiveRecord::Migration[7.0]
  def change
    enable_extension 'postgis'
    enable_extension 'postgis_topology'
    enable_extension 'postgis_raster'
    enable_extension 'address_standardizer'
    enable_extension 'address_standardizer_data_us'
    create_schema 'tiger', if_not_exists: true
    enable_extension 'postgis_tiger_geocoder'
  end
end
