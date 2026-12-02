# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)

if Rails.env.development? || Rails.configuration.needs_seeds
  seeded_stadiums = %w[anfield-road wembley-stadium hampden-park millennium-stadium]
  complete_seed = TrainStation.exists? && Stadium.where(slug: seeded_stadiums).count == seeded_stadiums.length

  unless complete_seed
    connection = ActiveRecord::Base.connection

    ActiveRecord::Base.transaction do
      connection.execute('TRUNCATE stadia, train_stations RESTART IDENTITY')
      connection.execute(File.read(Rails.configuration.trainline_eu_dataset))
      connection.execute <<~SQL.squish
        SELECT SETVAL('train_stations_id_seq', (SELECT MAX(id) FROM train_stations));
      SQL

      Stadium.create!(
        [
          {
            name: 'Anfield Road',
            slug: 'anfield-road',
            team: 'Liverpool F. C.',
            latitude: 53.43083,
            longitude: -2.96083,
          },
          {
            name: 'Wembley Stadium',
            slug: 'wembley-stadium',
            team: 'England National Football Team',
            latitude: 51.555556,
            longitude: -0.279444,
          },
          {
            name: 'Hampden Park',
            slug: 'hampden-park',
            team: 'Scotland National Football Team',
            latitude: 55.8259,
            longitude: -4.2520,
          },
          {
            name: 'Millennium Stadium',
            slug: 'millennium-stadium',
            team: 'Wales National Football Team',
            latitude: 51.4781,
            longitude: -3.1825,
          },
        ],
      )
    end
  end
end
